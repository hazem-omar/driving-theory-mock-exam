import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/exam_model.dart';
import '../../../core/models/question_model.dart';
import '../../../core/models/answer_key_model.dart';
import '../../../core/state/request_status.dart';
import 'exam_management_state.dart';

typedef SaveExam = Future<void> Function(
  ExamModel exam,
  List<QuestionModel> questions,
  List<AnswerKeyModel> answerKeys,
);

class ExamManagementCubit extends Cubit<ExamManagementState> {
  ExamManagementCubit(this.categoryId, this.write)
    : super(const ExamManagementState());

  final String categoryId;
  final SaveExam write;

  int _nextId = 1;

  void _edit(ExamManagementState next) {
    if (!state.saving && state.status != RequestStatus.success) {
      emit(next.copyWith(status: RequestStatus.initial));
    }
  }

  void title(String v) => _edit(state.copyWith(title: v));
  void duration(String v) => _edit(state.copyWith(duration: v));
  void date(DateTime v) => _edit(state.copyWith(date: v));
  void showScore(bool v) => _edit(state.copyWith(showScore: v));

  void _replace(List<DraftQuestion> rows) =>
      _edit(state.copyWith(questions: List.unmodifiable(rows)));

  void add() => _replace([...state.questions, DraftQuestion(_nextId++)]);

  void remove(int id) {
    if (state.questions.length > 1) {
      _replace(state.questions.where((q) => q.id != id).toList());
    }
  }

  void change(int id, {String? text, bool? answer}) {
    _replace([
      for (final q in state.questions)
        if (q.id == id)
          DraftQuestion(id, text ?? q.text, answer ?? q.answer)
        else
          q,
    ]);
  }

  Future<void> save() async {
    final draft = state;

    if (draft.saving ||
        draft.status == RequestStatus.success ||
        !draft.valid ||
        categoryId.trim().isEmpty) {
      return;
    }

    emit(draft.copyWith(status: RequestStatus.loading));

    final exam = ExamModel(
      id: '',
      categoryId: categoryId,
      title: draft.title.trim(),
      date: draft.date!,
      duration: draft.minutes,
      showFinalScore: draft.showScore,
    );

    final questions = <QuestionModel>[];
    final answerKeys = <AnswerKeyModel>[];

    for (int i = 0; i < draft.questions.length; i++) {
      final questionId = i.toString().padLeft(8, '0');
      final draftQuestion = draft.questions[i];

      questions.add(
        QuestionModel(id: questionId, text: draftQuestion.text.trim()),
      );

      answerKeys.add(
        AnswerKeyModel(
          questionId: questionId,
          correctAnswer: draftQuestion.answer!,
        ),
      );
    }

    try {
      await write(exam, questions, answerKeys);

      if (!isClosed) {
        emit(draft.copyWith(status: RequestStatus.success));
      }
    } catch (error, trace) {
      if (!isClosed) {
        addError(error, trace);
        emit(draft.copyWith(status: RequestStatus.error));
      }
    }
  }
}
