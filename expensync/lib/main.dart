import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/budget_service.dart';
import 'services/group_service.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/personal/personal_expense_screen.dart';
import 'screens/group/group_home_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BudgetService()),
        ChangeNotifierProvider(create: (_) => GroupService()),
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: MaterialApp(
        title: 'ExpenseSync',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => AuthWrapper(),
          '/welcome': (context) => WelcomeScreen(),
          '/personal': (context) => PersonalExpenseScreen(),
          '/groups': (context) => GroupHomeScreen(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        print(
            'AuthWrapper build - isLoading: ${authService.isLoading}, isAuthenticated: ${authService.isAuthenticated}');

        if (authService.isLoading) {
          print('Showing loading screen');
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (authService.isAuthenticated) {
          print('Showing welcome screen');
          return WelcomeScreen();
        }

        print('Showing login screen');
        return LoginScreen();
      },
    );
  }
}
