part of '../../stats_screen.dart';

class DayReflectionRecordCard extends StatelessWidget {
  const DayReflectionRecordCard({required this.record, super.key});

  final DayReflectionRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final logged = record.loggedAt != null;
    final title = logged && record.isPrivate
        ? 'Private reflection'
        : record.title;

    return DayGenericRecordCard(
      title: title,
      targetLabel: 'Reflection check-in',
      completedLabel: logged ? _statusText(record.status) : 'Not marked',
      progress: record.isPositive ? 1 : 0,
      status: record.isPositive
          ? DayRecordStatus.completed
          : logged
          ? DayRecordStatus.missed
          : DayRecordStatus.notMarked,
      accent: tokens.reflectionAccent,
    );
  }
}
