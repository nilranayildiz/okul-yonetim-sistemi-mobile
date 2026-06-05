import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import 'admin_home_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final AppUser user;

  const AdminDashboardScreen({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return AdminHomeScreen(user: user);
  }
}