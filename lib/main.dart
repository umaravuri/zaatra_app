import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/customer_payment_request_service.dart';
import 'core/config/app_env.dart';
import 'core/navigation/app_navigator.dart';
import 'core/theme/app_theme.dart';
import 'views/screens/authorization/login_screen_115.dart';
import 'views/screens/authorization/role_selection_screen_27.dart';
import 'views/screens/customer/customer-stay/customer_home_screen_38.dart';
import 'views/screens/driver/driver-main/driver_home_dashboard_screen_83.dart';
import 'views/screens/host_updated/host_screens_gallery_screen.dart';
import 'views/screens/splash/splash_screen.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Background message: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppEnv.init();
  await Firebase.initializeApp();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  final messaging = FirebaseMessaging.instance;
  final settings = await messaging.requestPermission();
  debugPrint('Notification permission: ${settings.authorizationStatus}');

  final token = await messaging.getToken();
  debugPrint('FCM Token: $token');

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('Foreground message: ${message.notification?.title} - ${message.notification?.body}');
  });

  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    debugPrint('Opened from notification: ${message.messageId}');
  });

  runApp(const ZaatraApp());
}



class ZaatraApp extends StatelessWidget {
  final Widget? initialScreen;
  const ZaatraApp({super.key, this.initialScreen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: CustomerPaymentRequestService.navigatorKey,
      title: 'Zaatra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme.copyWith(
        textTheme: GoogleFonts.poppinsTextTheme(AppTheme.lightTheme.textTheme),
      ),
      home: initialScreen ?? const SplashScreen(),
      routes: {
        AppRoutes.splash: (context) => const SplashScreen(),
        AppRoutes.login: (context) => const LoginScreen(),
        AppRoutes.roleSelection: (context) => const RoleSelectionScreen(),
        AppRoutes.driverHome: (context) => const DriverHomeDashboardScreen83(),
        AppRoutes.customerHome: (context) => const CustomerHomeScreen(),
        '/driver_dashboard': (context) => const DriverHomeDashboardScreen83(),
        '/host_gallery': (context) => const HostScreensGalleryScreen(),
      },
    );
  }
}
