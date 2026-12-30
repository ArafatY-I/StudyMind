import { test, afterEach } from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';

const realFetch = globalThis.fetch;
afterEach(() => {
  globalThis.fetch = realFetch;
});

const env = { GEMINI_API_KEY: 'k', ACCESS_CODE: 'open-sesame', FIREBASE_PROJECT_ID: 'demo' };

const call = (path, { token = 'open-sesame', body, environment = env } = {}) =>
  worker.fetch(
    new Request(`https://x${path}`, {
      method: body === undefined ? 'GET' : 'POST',
      headers: token ? { Authorization: `Bearer ${token}` } : {},
      body: body === undefined ? undefined : JSON.stringify(body),
    }),
    environment,
  );

test('rejects missing or wrong credentials', async () => {
  assert.equal((await call('/v1/health', { token: '' })).status, 401);
  assert.equal((await call('/v1/health', { token: 'nope' })).status, 401);
  assert.equal((await call('/v1/health')).status, 200);
});

test('fails closed when no access method is configured', async () => {
  const response = await call('/v1/health', { environment: { GEMINI_API_KEY: 'k' } });
  assert.equal(response.status, 500);
});

async function firebaseToken(claims) {
  const pair = await crypto.subtle.generateKey(
    { name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' },
    true,
    ['sign', 'verify'],
  );
  const jwk = { ...(await crypto.subtle.exportKey('jwk', pair.publicKey)), kid: 'one' };
  globalThis.fetch = async () => new Response(JSON.stringify({ keys: [jwk] }));
  const encode = (v) => Buffer.from(JSON.stringify(v)).toString('base64url');
  const unsigned = `${encode({ alg: 'RS256', kid: 'one' })}.${encode(claims)}`;
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', pair.privateKey, Buffer.from(unsigned));
  return `${unsigned}.${Buffer.from(signature).toString('base64url')}`;
}

test('accepts a valid Firebase token and rejects bad ones', async () => {
  const now = Math.floor(Date.now() / 1000);
  const good = { aud: 'demo', iss: 'https://securetoken.google.com/demo', sub: 'u1', iat: now, exp: now + 600 };
  const token = await firebaseToken(good);
  assert.equal((await call('/v1/health', { token })).status, 200);
  const [h, , s] = token.split('.');
  const forged = `${h}.${Buffer.from(JSON.stringify({ ...good, sub: 'u2' })).toString('base64url')}.${s}`;
  assert.equal((await call('/v1/health', { token: forged })).status, 401);
  for (const bad of [{ aud: 'other' }, { exp: now - 1 }]) {
    assert.equal((await call('/v1/health', { token: await firebaseToken({ ...good, ...bad }) })).status, 401);
  }
});

test('embeds with the right task type and keeps the key out of the URL', async () => {
  let seen;
  globalThis.fetch = async (url, init) => {
    seen = { url, body: JSON.parse(init.body) };
    return new Response(JSON.stringify({ embeddings: [{ values: [1, 2] }] }));
  };
  const response = await call('/v1/embed', { body: { texts: ['hi'], kind: 'query' } });
  assert.deepEqual((await response.json()).vectors, [[1, 2]]);
  assert.equal(seen.body.requests[0].taskType, 'RETRIEVAL_QUERY');
  assert.ok(!seen.url.includes('key='));
});

test('returns segments from the model and passes the image', async () => {
  let sent;
  const segments = [{ kind: 'document', text: 'A', cites: ['c1'] }];
  globalThis.fetch = async (_, init) => {
    sent = JSON.parse(init.body);
    return new Response(
      JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ segments }) }] } }] }),
    );
  };
  const response = await call('/v1/chat', {
    body: {
      question: 'Why?',
      sources: [{ id: 'c1', page: 3, text: 'Because.' }],
      image: { page: 3, data: 'AAAA' },
    },
  });
  assert.deepEqual(await response.json(), { segments });
  assert.ok(sent.contents.at(-1).parts.some((p) => p.inlineData));
});

test('reports bad input, rate limits and unreadable answers', async () => {
  assert.equal((await call('/v1/embed', { body: { texts: [] } })).status, 400);
  globalThis.fetch = async () => new Response('', { status: 429 });
  assert.equal((await call('/v1/chat', { body: { question: 'q' } })).status, 429);
  globalThis.fetch = async () => new Response(JSON.stringify({ candidates: [] }));
  assert.equal((await call('/v1/chat', { body: { question: 'q' } })).status, 502);
});

test('passes on the provider reason without the key', async () => {
  const real = globalThis.fetch;
  globalThis.fetch = async () =>
    new Response(
      JSON.stringify({ error: { message: "Consumer 'api_key:AIzaSecret_1' and test-key suspended." } }),
      { status: 403 },
    );
  try {
    const response = await worker.fetch(
      new Request('https://x/v1/embed', {
        method: 'POST',
        headers: { Authorization: 'Bearer open-sesame' },
        body: JSON.stringify({ texts: ['a'] }),
      }),
      { GEMINI_API_KEY: 'test-key', ACCESS_CODE: 'open-sesame' },
    );
    const { error } = await response.json();
    assert.match(error, /403: Consumer .*suspended/);
    assert.doesNotMatch(error, /AIzaSecret_1|test-key/);
  } finally {
    globalThis.fetch = real;
  }
});

test('uses Workers AI when the binding exists, with no key', async () => {
  const calls = [];
  const AI = {
    run: async (model, input) => {
      calls.push({ model, input });
      if (input.text) return { data: input.text.map(() => [1, 0]) };
      if (input.response_format) throw new Error('format not supported');
      const content = '```json\n{"segments":[{"kind":"beyond","text":"Hi","cites":[]}]}\n```';
      return { choices: [{ message: { content } }] };
    },
  };
  const environment = { AI, ACCESS_CODE: 'open-sesame' };

  const embedded = await call('/v1/embed', { environment, body: { texts: ['a', 'b'] } });
  assert.deepEqual((await embedded.json()).vectors, [[1, 0], [1, 0]]);

  const chatted = await call('/v1/chat', {
    environment,
    body: { question: 'Hi?', image: { page: 1, data: 'AAAA' } },
  });
  assert.equal(chatted.status, 200);
  assert.equal((await chatted.json()).segments[0].text, 'Hi');
  const sent = calls.at(-1).input.messages.at(-1).content;
  assert.ok(sent.some((p) => p.image_url?.url === 'data:image/png;base64,AAAA'));
});

test('reports the Workers AI daily limit as 429', async () => {
  const AI = {
    run: async () => {
      throw new Error('4006: you have used up your daily free allocation of neurons');
    },
  };
  const response = await call('/v1/embed', {
    environment: { AI, ACCESS_CODE: 'open-sesame' },
    body: { texts: ['a'] },
  });
  assert.equal(response.status, 429);
});

test('open access needs no code, and only when switched on', async () => {
  const AI = { run: async () => ({ data: [[1]] }) };
  const open = { AI, OPEN_ACCESS: 'true' };
  assert.equal((await call('/v1/health', { token: '', environment: open })).status, 200);
  const closed = { AI, OPEN_ACCESS: 'false', ACCESS_CODE: 'x' };
  assert.equal((await call('/v1/health', { token: '', environment: closed })).status, 401);
});

test('generates study material and rejects bad requests', async () => {
  const AI = {
    run: async () => ({ choices: [{ message: { content: '{"items":[{"front":"Q","back":"A","cites":["p1c0"]}]}' } }] }),
  };
  const environment = { AI, ACCESS_CODE: 'open-sesame' };
  const sources = [{ id: 'p1c0', page: 1, text: 'A.' }];
  const ok = await call('/v1/generate', { environment, body: { kind: 'flashcards', sources } });
  assert.equal((await ok.json()).items[0].front, 'Q');
  for (const body of [
    { kind: 'nope', sources },
    { kind: '__proto__', sources },
    { kind: 'quiz', sources: [] },
    { kind: 'quiz', sources, count: 99 },
  ]) {
    assert.equal((await call('/v1/generate', { environment, body })).status, 400);
  }
});
