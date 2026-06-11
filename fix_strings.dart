import 'dart:io';

void main() {
  final files = [
    'lib/src/features/stats/presentation/widgets/stats_monthly_prayer_card.dart',
    'lib/src/features/stats/presentation/widgets/stats_monthly_other_progress.dart',
  ];

  for (final path in files) {
    final file = File(path);
    var content = file.readAsStringSync();
    
    // Replace \$ with $
    content = content.replaceAll(r'\$', r'$');
    
    file.writeAsStringSync(content);
  }
}
