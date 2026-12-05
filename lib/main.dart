import 'package:flutter/material.dart';

import 'screens/fresh_pixel_dashboard_screen.dart';
import 'screens/member_dashboard_screen.dart';
import 'theme/member_theme.dart';

void main() => runApp(const BadGymApp(useFreshPixelDashboard: true));

class BadGymApp extends StatelessWidget {
  const BadGymApp({
    this.autoRotateModules = false,
    this.useFreshPixelDashboard = false,
    super.key,
  });

  final bool autoRotateModules;
  final bool useFreshPixelDashboard;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BAD GYM Member Intelligence',
      debugShowCheckedModeBanner: false,
      theme: MemberTheme.light,
      home: useFreshPixelDashboard
          ? const FreshPixelDashboardScreen()
          : MemberDashboardScreen(autoRotateModules: autoRotateModules),
    );
  }
}
