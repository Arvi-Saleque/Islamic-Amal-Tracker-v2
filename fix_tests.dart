import 'dart:io';

void main() {
  final dir = Directory('test/features/home/presentation/smart/rules');
  for (final file in dir.listSync().whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    var content = file.readAsStringSync();

    content = content.replaceAll(
      'incompleteAmalItems',
      'pendingAmalCandidates',
    );
    content = content.replaceAll(
      'incompleteDhikrItems',
      'pendingDhikrCandidates',
    );

    // Fix HomeAmalSummary to include allPendingItems mapping to topItems if not present
    content = content.replaceAllMapped(
      RegExp(r'topItems:\s*(\[[^\]]*\]|\w+),'),
      (match) {
        final topItems = match.group(1);
        return 'topItems: $topItems, allPendingItems: $topItems,';
      },
    );

    content = content.replaceAllMapped(
      RegExp(r'topActiveItems:\s*(\[[^\]]*\]|\w+),'),
      (match) {
        final topItems = match.group(1);
        return 'topActiveItems: $topItems, allPendingItems: $topItems,';
      },
    );

    // Replace now: now, with pendingAmalCandidates: X, pendingDhikrCandidates: Y, now: now
    content = content.replaceAllMapped(RegExp(r'now:\s*(now[^,]*),'), (match) {
      if (file.path.contains('silent_success_rule_test')) {
        return 'pendingAmalCandidates: [], pendingDhikrCandidates: [], now: ${match.group(1)},';
      }
      return 'pendingAmalCandidates: topAmalItems, pendingDhikrCandidates: topDhikrItems, now: ${match.group(1)},';
    });

    file.writeAsStringSync(content);
  }
}
