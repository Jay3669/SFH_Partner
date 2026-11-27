import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth/auth_provider.dart';
import '../features/authentication/login_screen.dart';
import '../features/navigation/role_shell.dart';
import 'theme/app_theme.dart';

class StaffApp extends StatelessWidget {
  const StaffApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return MaterialApp(
      title: 'Surya Food Hub Staff',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: auth.restoring
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : auth.isAuthenticated
          ? const RoleShell()
          : const LoginScreen(),
    );
  }
}
