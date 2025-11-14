import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_auth_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/gallery_screen.dart';
import 'screens/gallery_detail_screen.dart';
import 'screens/events_screen.dart';
import 'screens/event_detail_screen.dart';
import 'screens/news_screen.dart';
import 'screens/news_detail_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/account_screen.dart';
import 'screens/change_password_screen.dart';
import 'screens/contact_screen.dart';
import 'screens/change_avatar_screen.dart';
import 'screens/notification_settings_screen.dart';
import 'screens/about_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gallery4U',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/welcome': (_) => const WelcomeAuthScreen(),
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/forgot': (_) => const ForgotPasswordScreen(),
        '/home': (_) => const HomeScreen(),
        '/gallery': (_) => const GalleryScreen(),
        '/gallery/detail': (_) => const GalleryDetailScreen(),
        '/events': (_) => const EventsScreen(),
        '/events/detail': (_) => const EventDetailScreen(),
        '/news': (_) => const NewsScreen(),
        '/news/detail': (_) => const NewsDetailScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/account': (_) => const AccountScreen(),
        '/account/change-avatar': (_) => ChangeAvatarScreen(),
        '/account/change-password': (_) => ChangePasswordScreen(),
        '/contact': (_) => const ContactScreen(),
        '/notifications': (_) => NotificationSettingsScreen(),
        '/about': (_) => const AboutScreen(),
      },
    );
  }
}
