import 'package:flutter/material.dart';

class FloatingBottomNavItem {
  const FloatingBottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final VoidCallback onTap;
}
