import 'package:flutter/material.dart';

import 'app_edition.dart';
import 'screens/member_dashboard_screen.dart';
import 'theme/member_theme.dart';

void main() => runApp(const BadGymApp());

class BadGymApp extends StatelessWidget {
  const BadGymApp({
    this.autoRotateModules = false,
    this.userEdition = kIsUserEdition,
    super.key,
  });

  final bool autoRotateModules;
  final bool userEdition;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BAD GYM Member Intelligence',
      debugShowCheckedModeBanner: false,
      theme: MemberTheme.light,
      home: MemberDashboardScreen(
        autoRotateModules: autoRotateModules,
        userEdition: userEdition,
      ),
    );
  }
}
