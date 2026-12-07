import 'package:material_ui/material_ui.dart';

class ExaminerApp extends StatelessWidget {
  const ExaminerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Examiner App',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(child: Text('Examiner App - Firebase Connected')),
      ),
    );
  }
}
