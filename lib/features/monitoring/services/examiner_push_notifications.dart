import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;

import '../../../firebase_options.dart';

/// FCM registration and tap handling for the Examiner application only.
class ExaminerPushNotifications {
  ExaminerPushNotifications._();

  static final ExaminerPushNotifications instance =
      ExaminerPushNotifications._();

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  bool _initialized = false;

  Future<void> initialize({required void Function() openMonitoring}) async {
    if (_initialized) return;

    final platform = _supportedPlatform;
    if (platform == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final tokenResult = await user.getIdTokenResult();
    if (tokenResult.claims?['role'] != 'examiner') return;

    final messaging = FirebaseMessaging.instance;
    try {
      await messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (_) {
      // Keep app startup and message-tap wiring available if permission
      // prompting is unavailable on a device or denied by the OS.
    }

    // Register listeners before the network token request so a token fetch
    // failure cannot disable tap handling or later token refreshes.
    // ignore: deprecated_member_use
    _tokenSubscription = messaging.onTokenRefresh.listen(
      (token) => unawaited(
        _saveToken(user.uid, platform, token).catchError((Object _) {}),
      ),
    );

    // FCM notification payloads are not displayed automatically while the app
    // is foregrounded. CompletionNotifier handles this case in the UI, so do
    // not also show a local notification.
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((_) {});
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      if (message.data['destination'] == 'monitoring') openMonitoring();
    });
    try {
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage?.data['destination'] == 'monitoring') {
        WidgetsBinding.instance.addPostFrameCallback((_) => openMonitoring());
      }
    } catch (_) {
      // A cold-start message lookup must not block the Examiner application.
    }

    try {
      // ignore: deprecated_member_use
      await _saveToken(user.uid, platform, await messaging.getToken());
    } catch (_) {
      // The refresh listener above can register a token once FCM recovers.
    }
    _initialized = true;
  }

  String? get _supportedPlatform {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        DefaultFirebaseOptions.android.appId.isNotEmpty ? 'android' : null,
      TargetPlatform.iOS =>
        DefaultFirebaseOptions.ios.appId.isNotEmpty ? 'ios' : null,
      _ => null,
    };
  }

  Future<void> _saveToken(String uid, String platform, String? token) async {
    if (token == null || token.isEmpty) return;

    final tokenHash = sha256.convert(token.codeUnits).toString();
    await FirebaseFirestore.instance
        .collection('examinerDeviceTokens')
        .doc('${uid}_$tokenHash')
        .set({
          'uid': uid,
          'token': token,
          'platform': platform,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _initialized = false;
  }
}

@pragma('vm:entry-point')
Future<void> examinerFirebaseBackgroundHandler(RemoteMessage _) async {
  // FCM's notification payload is displayed by Android when the app is in
  // background/terminated. Initialize Firebase for the background isolate.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}
