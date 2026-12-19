import 'package:flutter/material.dart';

import '../../../../../shared/widgets/fixit_ui.dart';

class WorkerBottomNav extends StatelessWidget {
  final int currentIndex;

  const WorkerBottomNav({super.key, required this.currentIndex});

  static const items = [
    FixNavItem(Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Dashboard', '/worker-home'),
    FixNavItem(Icons.handyman_outlined, Icons.handyman_rounded, 'Services', '/worker-services'),
    FixNavItem(Icons.work_outline_rounded, Icons.work_rounded, 'Jobs', '/worker-bookings'),
    FixNavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Profile', '/worker-profile'),
  ];

  @override
  Widget build(BuildContext context) => FixBottomNav(currentIndex: currentIndex, items: items);
}
