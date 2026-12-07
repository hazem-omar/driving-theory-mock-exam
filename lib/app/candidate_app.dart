import 'package:material_ui/material_ui.dart';

class CandidateApp extends StatelessWidget {
  const CandidateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Candidate App',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(child: Text('Candidate App - Firebase Connected')),
      ),
    );
  }
}
