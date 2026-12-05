import 'package:flutter/material.dart';

import 'core/app_state.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProdigyHubApp());
}

class ProdigyHubApp extends StatefulWidget {
  const ProdigyHubApp({super.key});

  @override
  State<ProdigyHubApp> createState() => _ProdigyHubAppState();
}

class _ProdigyHubAppState extends State<ProdigyHubApp> {
  final AppState appState = AppState();
  bool showSplash = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => showSplash = false);
    });
  }

  @override
  void dispose() {
    appState.dispose();
    super.dispose();
  }

  Widget _authenticationScreen() {
    switch (appState.authPage) {
      case AuthPage.login:
        return LoginScreen(state: appState);
      case AuthPage.register:
        return RegisterScreen(state: appState);
      case AuthPage.forgotPassword:
        return ForgotPasswordScreen(state: appState);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'Prodigy Hub',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: appState.themeMode,
          home: showSplash
              ? const SplashScreen()
              : appState.currentRole == null
                  ? _authenticationScreen()
                  : AppShell(state: appState),
        );
      },
    );
  }
}
