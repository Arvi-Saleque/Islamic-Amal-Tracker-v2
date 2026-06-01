import 'dart:io';

void main() {
  final files = ['lib/l10n/app_en.arb', 'lib/l10n/app_bn.arb'];
  final keysToRemove = [
    'gentleBeep',
    'beepLabel',
    'beepDesc',
    'reminderReliabilityTestGentleBeep',
    'reminderReliabilityGentleBeepTestTitle',
    'reminderReliabilityGentleBeepTestBody',
    'reminderReliabilityGentleBeepTestShown',
    'reminderReliabilityGentleBeepTestFailed',
    'reminderDoneEmptyDescription'
  ];

  for (final filePath in files) {
    final file = File(filePath);
    var content = file.readAsStringSync();
    
    for (final key in keysToRemove) {
      final pattern = RegExp(r'\s*"' + key + r'"\s*:\s*".*?"\s*,?', multiLine: true);
      content = content.replaceAll(pattern, '');
    }

    // Fix any trailing commas before the closing brace
    content = content.replaceAll(RegExp(r',\s*\}'), '\n}');
    file.writeAsStringSync(content);
    print('Cleaned $filePath');
  }
}
