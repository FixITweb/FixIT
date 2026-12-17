import 'package:flutter/material.dart';

import '../../../../../shared/widgets/fixit_ui.dart';

class BottomNav extends StatelessWidget {
  final int currentIndex;

  const BottomNav({super.key, required this.currentIndex});

  static const items = [
    FixNavItem(Icons.explore_outlined, Icons.explore_rounded, 'Explore', '/customer-home'),
    FixNavItem(Icons.assignment_outlined, Icons.assignment_rounded, 'Requests', '/requests'),
    FixNavItem(Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'AI Guide', '/ai-guide'),
    FixNavItem(Icons.event_available_outlined, Icons.event_available_rounded, 'Bookings', '/bookings'),
    FixNavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Profile', '/customer-profile'),
  ];

  @override
  Widget build(BuildContext context) => FixBottomNav(currentIndex: currentIndex, items: items);
}
