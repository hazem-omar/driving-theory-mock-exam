import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/category_model.dart';
import '../../../../core/state/request_status.dart';
import '../../cubit/exam_management_cubit.dart';
import '../../cubit/exam_management_state.dart';

class CreateExamPage extends StatelessWidget {
  const CreateExamPage({
    super.key,
    required this.category,
    required this.onSave,
  });
  final CategoryModel category;
  final SaveExam onSave;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ExamManagementCubit(category.id, onSave),
    child: _ExamForm(category.name),
  );
}

class _ExamForm extends StatefulWidget {
  const _ExamForm(this.category);
  final String category;
  @override
  State<_ExamForm> createState() => _ExamFormState();
}

class _ExamFormState extends State<_ExamForm> {
  final form = GlobalKey<FormState>();

  Widget question(ExamManagementCubit cubit, DraftQuestion q, int i) => Card(
    key: ValueKey(q.id),
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Question ${i + 1}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Remove question',
                icon: const Icon(Icons.delete_outline),
                onPressed: cubit.state.questions.length == 1
                    ? null
                    : () => cubit.remove(q.id),
              ),
            ],
          ),
          TextFormField(
            initialValue: q.text,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Statement'),
            onChanged: (v) => cubit.change(q.id, text: v),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter a statement' : null,
          ),
          const SizedBox(height: 16),
          const Text('Correct answer'),
          FormField<bool>(
            initialValue: q.answer,
            validator: (v) => v == null ? 'Choose True or False' : null,
            builder: (field) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  children: [
                    for (final value in [true, false])
                      ChoiceChip(
                        label: Text(value ? 'True' : 'False'),
                        selected: q.answer == value,
                        onSelected: (_) {
                          field.didChange(value);
                          cubit.change(q.id, answer: value);
                        },
                      ),
                  ],
                ),
                if (field.hasError)
                  Text(
                    field.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExamManagementCubit>();
    return BlocConsumer<ExamManagementCubit, ExamManagementState>(
      listener: (context, state) {
        if (state.status == RequestStatus.success) Navigator.pop(context, true);
        if (state.status == RequestStatus.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save. Your draft is still here.'),
            ),
          );
        }
      },
      builder: (context, state) => PopScope(
        canPop: !state.saving,
        child: Scaffold(
          appBar: AppBar(title: const Text('Create exam')),
          body: SafeArea(
            child: AbsorbPointer(
              absorbing: state.saving,
              child: Form(
                key: form,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'LICENSE CATEGORY',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      Text(
                        widget.category,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        onChanged: cubit.title,
                        decoration: const InputDecoration(
                          labelText: 'Exam title',
                        ),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Enter a title' : null,
                      ),
                      const SizedBox(height: 16),
                      FormField<DateTime>(
                        validator: (v) => v == null ? 'Select a date' : null,
                        builder: (field) => InkWell(
                          onTap: () async {
                            final chosen = await showDatePicker(
                              context: context,
                              initialDate: state.date ?? DateTime.now(),
                              firstDate: DateTime(1900),
                              lastDate: DateTime(2100, 12, 31),
                            );
                            if (chosen != null && field.mounted) {
                              field.didChange(chosen);
                              cubit.date(chosen);
                            }
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Exam date',
                              errorText: field.errorText,
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                              ),
                            ),
                            child: Text(
                              state.date?.toIso8601String().substring(0, 10) ??
                                  'Pick a date',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        keyboardType: TextInputType.number,
                        onChanged: cubit.duration,
                        decoration: const InputDecoration(
                          labelText: 'Duration in minutes',
                        ),
                        validator: (v) =>
                            (int.tryParse((v ?? '').trim(), radix: 10) ?? 0) > 0
                            ? null
                            : 'Enter a positive whole number',
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Show final score'),
                        subtitle: const Text('Let candidates see their result'),
                        value: state.showScore,
                        onChanged: cubit.showScore,
                      ),
                      const Divider(),
                      Text(
                        'Questions (${state.questions.length})',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      for (int i = 0; i < state.questions.length; i++)
                        question(cubit, state.questions[i], i),
                      OutlinedButton.icon(
                        onPressed: cubit.add,
                        icon: const Icon(Icons.add),
                        label: const Text('Add question'),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: state.saving
                            ? null
                            : () {
                                if (form.currentState!.validate()) cubit.save();
                              },
                        child: Text(state.saving ? 'Saving…' : 'Save exam'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
