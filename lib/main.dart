import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/amal_tracker_app.dart';
import 'src/features/reminders/data/reminder_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ReminderNotificationService().initialize();
  runApp(const ProviderScope(child: AmalTrackerApp()));
}
