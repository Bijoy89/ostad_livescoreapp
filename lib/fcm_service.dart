import 'package:firebase_messaging/firebase_messaging.dart';

import 'local_notification_service..dart';

class FcmService {
  static Future<void> initialize() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: true,
      criticalAlert: true,
      sound: true,
    );

    // Foreground - app already in view
    FirebaseMessaging.onMessage.listen(_handleRemoteMessage);

    // Background - app is open, but not in view
    FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessage);

    // Terminated - app is fully close
    FirebaseMessaging.onBackgroundMessage(onBackgroundNotification);
  }

  static void _handleRemoteMessage(RemoteMessage message) {
    print(message.notification?.title);
    print(message.notification?.body);
    print(message.data);

    //  SHOW LOCAL NOTIFICATION
    final String title =
        message.notification?.title ?? 'Live Match Update';
    final String body =
        message.notification?.body ?? 'Score updated';

    LocalNotificationService.showNotification(
      title: title,
      body: body,
    );
  }

  static Future<String?> getToken() async {
    return FirebaseMessaging.instance.getToken();
  }

  static void listenTokenOnChange() {
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      print(newToken);
      // Send to db
    });
  }
}
// Annotate this function for AOT
@pragma('vm:entry-point')
Future<void> onBackgroundNotification(RemoteMessage message) async {
  print("Background message received:");
  print(message.notification?.title);
  print(message.notification?.body);

  // Show local notification for background messages
  if (message.notification != null) {
    await LocalNotificationService.showNotification(
      title: message.notification!.title ?? 'No Title',
      body: message.notification!.body ?? 'No Body',
    );
  }
}
