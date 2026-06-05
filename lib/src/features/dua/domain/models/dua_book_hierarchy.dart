import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';

/// Represents a top-level collection/book of Duas.
class DuaBook {
  final String id;
  final String Function(BuildContext) titleBuilder;
  final String Function(BuildContext) subtitleBuilder;
  final IconData icon;
  final int totalDuas;
  final List<DuaIndexGroup> groups;

  const DuaBook({
    required this.id,
    required this.titleBuilder,
    required this.subtitleBuilder,
    required this.icon,
    required this.totalDuas,
    required this.groups,
  });

  String getTitle(BuildContext context) => titleBuilder(context);
  String getSubtitle(BuildContext context) => subtitleBuilder(context);
}

/// Represents a categorized group of Duas within a book.
class DuaIndexGroup {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<DuaEntry> entries;
  final bool isLocked;
  final DuaCategory? category; // Original category for reference

  const DuaIndexGroup({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.icon,
    required this.entries,
    this.isLocked = false,
    this.category,
  });
}
