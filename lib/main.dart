import 'package:aqi/chatbot_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:aqi/view/login.dart';
import 'package:aqi/view/splash.dart';
import 'package:aqi/view/home.dart';
import 'package:aqi/view/form.dart';
import 'package:aqi/view/notifications_screen.dart';
 // Add this import
import 'package:aqi/view/services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('=== Starting Air Guard App ===');
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: kIsWeb
        ? const FirebaseOptions(
            apiKey: "AIzaSyCCP5QLC-HrYugxD2gbUJA7MLuKG3Fi7oQ",
            authDomain: "aqi-monitoring-41cda.firebaseapp.com",
            projectId: "aqi-monitoring-41cda",
            storageBucket: "aqi-monitoring-41cda.firebasestorage.app",
            messagingSenderId: "385398857892",
            appId: "1:385398857892:web:5f447768ce2eaa23cb0631",
          )
        : null,
  );
  
  // Initialize Notification Service
  await NotificationService().initialize();
  
  // Send welcome notification (optional)
  Future.delayed(const Duration(seconds: 3), () async {
    await NotificationService().sendWelcomeNotification();
  });
  
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Air Guard',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      
      // Set initial route to splash screen
      initialRoute: '/',
      
      // Define your routes
      routes: {
        '/': (context) => SplashScreen(),
        '/login': (context) => LoginScreen(),
        '/health-profile': (context) => HealthProfileForm(),
        '/dashboard': (context) => HomeScreen(),
        '/notifications': (context) => NotificationsScreen(),
        '/chatbot': (context) => ChatbotScreen(), // Add this line
      },
    );
  }
}