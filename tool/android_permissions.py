"""Prepares the generated Android project: permissions, name and icon."""
import shutil
from pathlib import Path

path = Path('android/app/src/main/AndroidManifest.xml')
text = path.read_text()
if 'RECORD_AUDIO' not in text:
    permissions = ''.join(
        f'    <uses-permission android:name="android.permission.{name}" />\n'
        for name in ('INTERNET', 'RECORD_AUDIO')
    )
    queries = ''.join(
        f'        <intent><action android:name="{action}" /></intent>\n'
        for action in (
            'android.speech.RecognitionService',
            'android.intent.action.TTS_SERVICE',
        )
    )
    text = text.replace('    <application', permissions + '    <application', 1)
    if '<queries>' in text:
        text = text.replace('<queries>\n', '<queries>\n' + queries, 1)
    else:
        text = text.replace('</manifest>', f'    <queries>\n{queries}    </queries>\n</manifest>')
    path.write_text(text)

text = path.read_text()
path.write_text(text.replace('android:label="studymind"', 'android:label="StudyMind"'))
shutil.copytree('tool/android_res', 'android/app/src/main/res', dirs_exist_ok=True)
