import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/models/category_model.dart';
import 'features/exams/data/firebase_exam_repository.dart';
import 'features/exams/presentation/pages/create_exam_page.dart';
import 'firebase_options.dart';

const demo = bool.fromEnvironment('EXAM_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!demo) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  final db = demo ? null : FirebaseFirestore.instance;
  final categories = db == null
      ? Stream.value(const [
          CategoryModel(id: 'demo', name: 'Passenger Car', imageUrl: ''),
        ])
      : db
            .collection(AppConstants.categoriesCollection)
            .snapshots()
            .map(
              (s) => s.docs
                  .map((d) => CategoryModel.fromMap(d.id, d.data()))
                  .toList(),
            );
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xff00685f),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: Scaffold(
        appBar: AppBar(
          title: Text(demo ? 'Preview • No database' : 'License categories'),
        ),
        body: StreamBuilder<List<CategoryModel>>(
          stream: categories,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Cannot read categories. Check Firebase access.'),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }  
            if (snapshot.data!.isEmpty) {
              return const Center(
                child: Text(
                  'Add a license category in the examiner app first.',
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Select a category to create an exam'),
                for (final category in snapshot.data!)
                  Card(
                    child: ListTile(
                      title: Text(category.name),
                      trailing: const Icon(Icons.add),
                      onTap: () async {
                        final saved = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute<bool>(
                            builder: (_) => CreateExamPage(
                              category: category,
                              onSave: db == null
                                  ? (exam, questions, answerKeys) async {}
                                  : FirebaseExamRepository(db).publish,
                            ),
                          ),
                        );
                        if (saved == true && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                demo
                                    ? 'Preview validated • Nothing saved'
                                    : 'Exam saved',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
