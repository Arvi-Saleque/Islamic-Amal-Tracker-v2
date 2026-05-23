import 'package:flutter/material.dart';

/// Mapping of category icon keys to material icons.
IconData duaIconForKey(String iconKey) {
  return switch (iconKey) {
    'auto_awesome' => Icons.auto_awesome_rounded,
    'brightness_3' => Icons.brightness_3_rounded,
    'school' => Icons.school_outlined,
    'menu_book' => Icons.menu_book_rounded,
    'wb_sunny' => Icons.wb_sunny_rounded,
    _ => Icons.volunteer_activism_rounded,
  };
}
