import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/exams/cubit/exam_management_cubit.dart';
import 'package:flutter_application_1/core/state/request_status.dart';

void main() {
  test('rejects incomplete drafts and keeps one question', () async {
    final c = ExamManagementCubit(
      'car',
      (_, _, _) async => fail('Unexpected save'),
    );

    addTearDown(c.close);

    c.remove(0);
    expect(c.state.questions.length, 1);

    c.title('Roads');
    c.date(DateTime(2027));
    c.duration('0');
    c.change(0, text: 'Stop', answer: false);

    await c.save();

    c.duration('10');
    c.add();
    c.change(1, text: 'No answer');

    await c.save();

    expect(c.state.valid, isFalse);
  });

  test('keeps False after deletion and ignores double submission', () async {
    final pending = Completer<void>();
    var count = 0;

    final c = ExamManagementCubit('car', (exam, questions, answerKeys) async {
      count++;

      expect(exam.categoryId, 'car');
      expect(exam.showFinalScore, isFalse);

      expect(questions.single.text, 'Second');
      expect(questions.single.id, answerKeys.single.questionId);
      expect(answerKeys.single.correctAnswer, isFalse);

      await pending.future;
    });

    addTearDown(c.close);

    c.title('Test');
    c.date(DateTime(2027));
    c.duration('15');
    c.showScore(false);

    c.add();
    c.change(1, text: 'Second', answer: false);
    c.remove(0);

    final saving = c.save();

    expect(c.state.saving, isTrue);

    await c.save();

    pending.complete();
    await saving;

    expect(count, 1);
    expect(c.state.status, RequestStatus.success);
  });

  test('failed save retains draft for retry', () async {
    var attempts = 0;

    final c = ExamManagementCubit('car', (_, _, _) async {
      if (++attempts == 1) {
        throw Exception('Offline');
      }
    });

    addTearDown(c.close);

    c.title('Roads');
    c.duration('10');
    c.date(DateTime(2027));
    c.change(0, text: 'Stop', answer: true);

    await c.save();

    expect(c.state.status, RequestStatus.error);
    expect(c.state.questions.single.text, 'Stop');

    await c.save();

    expect(c.state.status, RequestStatus.success);
  });
}
