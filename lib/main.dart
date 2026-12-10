import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:livekit_client/livekit_client.dart';
import 'firebase_options.dart';
import 'app_navigator.dart';
import 'services/firebase_service.dart';
import 'screens/home_screen.dart';
import 'screens/admin_import_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/update_role_screen.dart';
import 'screens/clear_data_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await LiveKitClient.initialize();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: AppNavigator.key,
      title: 'Prarobdho 95',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      home: const AuthWrapper(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/login': (context) => const SignInScreen(),
        '/admin-import': (context) => const AdminImportScreen(),
        '/update-role': (context) => const UpdateRoleScreen(),
        '/clear-data': (context) => const ClearDataScreen(),
      },
    );
  }
}

// Check if user is already signed in
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseService.currentUser;
    
    if (user != null) {
      return const HomeScreen();
    }
    
    return const SignInScreen();
  }
}
