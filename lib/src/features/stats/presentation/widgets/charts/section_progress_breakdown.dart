part of '../../stats_screen.dart';

class SectionProgressBreakdown extends StatelessWidget {
  const SectionProgressBreakdown({required this.stats, super.key});

  final List<StatsSectionStat> stats;

  @override
  Widget build(BuildContext context) {
    return StatsSectionGrid(stats: stats);
  }
}
