class AppNumberFormatter {
  static const List<String> _englishDigits = <String>[
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
  ];

  static const List<String> _bengaliDigits = <String>[
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  static const List<String> _arabicIndicDigits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  static const List<String> _extendedArabicIndicDigits = <String>[
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];

  static bool isBengaliLocale(String locale) {
    final normalizedLocale = locale.trim().toLowerCase().replaceAll('-', '_');

    return normalizedLocale == 'bn' || normalizedLocale.startsWith('bn_');
  }

  static String normalizeDigits(String text) {
    var normalizedText = text;

    for (var index = 0; index < _englishDigits.length; index++) {
      normalizedText = normalizedText
          .replaceAll(_bengaliDigits[index], _englishDigits[index])
          .replaceAll(_arabicIndicDigits[index], _englishDigits[index])
          .replaceAll(_extendedArabicIndicDigits[index], _englishDigits[index]);
    }

    return normalizedText;
  }

  static String localizeDigits(String text, String locale) {
    var localizedText = normalizeDigits(text);

    if (!isBengaliLocale(locale)) {
      return localizedText;
    }

    for (var index = 0; index < _englishDigits.length; index++) {
      localizedText = localizedText.replaceAll(
        _englishDigits[index],
        _bengaliDigits[index],
      );
    }

    return localizedText;
  }
}
