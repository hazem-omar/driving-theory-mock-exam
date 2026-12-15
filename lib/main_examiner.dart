import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'app/examiner_app.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'features/monitoring/services/examiner_push_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(examinerFirebaseBackgroundHandler);

  runApp(const ExaminerApp());
}
