import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../home/presentation/providers/home_date_provider.dart';
import '../../widgets/tracker_last_seven_days_selector.dart';
import '../providers/selected_reflection_date_controller.dart';

import '../../../../../core/onboarding/presentation/iam_showcase_target.dart';
import '../../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../reflection_showcase.dart';

class ReflectionDateSwitcher extends ConsumerWidget {
  const ReflectionDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ReflectionShowcase.buildTarget(
      context,
      stepIndex: 1,
      tourId: ShowcaseTourId.reflection,
      child: TrackerLastSevenDaysSelector(
        selectedDate: date,
        today: ref.watch(minuteTickerProvider),
        accent: context.tokens.reflectionAccent,
        onSelected: ref
            .read(selectedReflectionDateProvider.notifier)
            .selectDate,
      ),
    );
  }
}
