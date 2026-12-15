import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/attempt.dart';
import '../data/models/question.dart';
import '../data/monitoring_repository.dart';
import 'monitoring_state.dart';

/// Live monitoring logic. Used by two screens:
///  - Dashboard: examId == null, shows all active candidates.
///  - Monitor page: examId given, also loads questions and lets the
///    examiner switch between candidates with selectCandidate().
class MonitoringCubit extends Cubit<MonitoringState> {
  MonitoringCubit(
    this._repository, {
    this.examId,
    String? initialAttemptId,
  }) : super(const MonitoringLoading()) {
    _listenToActiveAttempts();
    if (examId != null) _loadQuestions();
    if (initialAttemptId != null) selectCandidate(initialAttemptId);
  }

  final MonitoringRepository _repository;
  final String? examId;

  StreamSubscription<List<Attempt>>? _activeSub;
  StreamSubscription<Attempt?>? _selectedSub;

  // The cubit remembers the latest pieces, then combines them into one state.
  List<Attempt> _active = [];
  List<Question> _questions = [];
  bool _activeLoaded = false;
  String? _selectedId;
  Attempt? _selected;
  bool _selectedReady = false;

  void _listenToActiveAttempts() {
    _activeSub = _repository.activeAttempts(examId: examId).listen(
      (attempts) {
        _active = attempts;
        _activeLoaded = true;
        // On the monitor page, pick the first candidate automatically.
        if (examId != null && _selectedId == null && attempts.isNotEmpty) {
          selectCandidate(attempts.first.id);
        }
        _emitLoaded();
      },
      onError: (Object e) {
        if (!isClosed) emit(MonitoringError(e.toString()));
      },
    );
  }

  Future<void> _loadQuestions() async {
    try {
      _questions = await _repository.questions(examId!);
      _emitLoaded();
    } catch (_) {
      // Questions are optional: answers still show without the text.
    }
  }

  /// Called by the UI when the examiner taps a candidate.
  void selectCandidate(String attemptId) {
    _selectedId = attemptId;
    _selected = null;
    _selectedReady = false;
    _selectedSub?.cancel(); // stop watching the previous candidate
    _selectedSub = _repository.attempt(attemptId).listen(
      (attempt) {
        _selected = attempt;
        _selectedReady = true;
        _emitLoaded();
      },
      onError: (Object e) {
        if (!isClosed) emit(MonitoringError(e.toString()));
      },
    );
    _emitLoaded();
  }

  void _emitLoaded() {
    if (isClosed || !_activeLoaded) return;
    emit(MonitoringLoaded(
      activeAttempts: _active,
      questions: _questions,
      selectedId: _selectedId,
      selectedAttempt: _selected,
      selectedLoading: _selectedId != null && !_selectedReady,
    ));
  }

  @override
  Future<void> close() {
    // Always cancel stream subscriptions, or they keep running.
    _activeSub?.cancel();
    _selectedSub?.cancel();
    return super.close();
  }
}
  