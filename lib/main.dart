import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'fcm_service.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'local_notification_service..dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print(' Firebase initialized');

    // Crashlytics error handling
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      print(' FlutterError captured: ${errorDetails.exception}');
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      print(' Platform error captured: $error');
      return true;
    };

    // Initialize Local Notifications
    try {
      await LocalNotificationService.initialize();
      print('LocalNotificationService initialized');
    } catch (e, st) {
      print(' Error initializing LocalNotificationService: $e');
    }

    // Initialize FCM
    try {
      await FcmService.initialize();
      print(' FCM Service initialized');
      final token = await FcmService.getToken();
      print('FCM Token: $token');
      FcmService.listenTokenOnChange();
    } catch (e, st) {
      print(' Error initializing FCM: $e');
    }

    // Initialize Google Mobile Ads
    try {
      await MobileAds.instance.initialize();
      print(' Mobile Ads initialized');


    } catch (e, st) {
      print('Error initializing Mobile Ads: $e');
    }

    // runApp(
//   DevicePreview(
//     enabled: false,
//     builder: (context) => MyApp(),
//   ),
// );

    // Run the app
    runApp( MyApp());
    print(' App started');

  } catch (e, st) {
    print('Fatal error in main(): $e');
    print(st);
  }
}
