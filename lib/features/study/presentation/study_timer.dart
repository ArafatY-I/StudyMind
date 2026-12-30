import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/study_models.dart';
import 'study_providers.dart';

/// Records how long a study screen stays open and in the foreground.
class StudyTimer extends ConsumerStatefulWidget {
  const StudyTimer({super.key, required this.documentId, required this.child});

  final String documentId;
  final Widget child;

  @override
  ConsumerState<StudyTimer> createState() => _StudyTimerState();
}

class _StudyTimerState extends ConsumerState<StudyTimer>
    with WidgetsBindingObserver {
  late final StudyController _study;
  DateTime? _start;

  @override
  void initState() {
    super.initState();
    // Kept now: ref cannot be used while disposing.
    _study = ref.read(studyProvider.notifier);
    _start = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
  }

  void _record() {
    final start = _start;
    _start = null;
    if (start == null) return;
    var seconds = DateTime.now().difference(start).inSeconds;
    if (seconds < 15) return; // A passing glance is not studying.
    if (seconds > 3600) seconds = 3600; // Probably left open.
    final session = StudySession(
      documentId: widget.documentId,
      start: start,
      seconds: seconds,
    );
    // Providers must not change while widgets are being torn down.
    unawaited(Future(() => _study.addSession(session)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start ??= DateTime.now();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _record();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _record();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
