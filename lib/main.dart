import 'package:flutter/material.dart';

import 'screens/fresh_purple_dashboard_screen.dart';
import 'screens/member_dashboard_screen.dart';
import 'theme/member_theme.dart';

void main() => runApp(const BadGymApp(useFreshPurpleDashboard: true));

class BadGymApp extends StatelessWidget {
  const BadGymApp({
    this.autoRotateModules = false,
    this.useFreshPurpleDashboard = false,
    super.key,
  });

  final bool autoRotateModules;
  final bool useFreshPurpleDashboard;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BAD GYM Member Intelligence',
      debugShowCheckedModeBanner: false,
      theme: MemberTheme.light,
      home: useFreshPurpleDashboard
          ? const FreshPurpleDashboardScreen()
          : MemberDashboardScreen(autoRotateModules: autoRotateModules),
    );
  }
}
