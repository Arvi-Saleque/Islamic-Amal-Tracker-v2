import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Returns one of 7 rotating Islamic motivational quotes,
/// cycled by today's day-of-month modulo 7.
final homeInsightProvider = Provider<HomeInsightQuote>((ref) {
  final index = DateTime.now().day % 7;
  return _quotes[index];
});

class HomeInsightQuote {
  const HomeInsightQuote({required this.text, required this.source});

  final String text;
  final String source;
}

const _quotes = [
  HomeInsightQuote(
    text: 'Every prayer is a conversation with Allah. Make it your best.',
    source: 'Daily Reminder',
  ),
  HomeInsightQuote(
    text:
        'The best of deeds are those done consistently, even if they are small.',
    source: 'Hadith — Bukhari & Muslim',
  ),
  HomeInsightQuote(
    text: 'Begin your day with the Name of Allah, and end it with gratitude.',
    source: 'Daily Reminder',
  ),
  HomeInsightQuote(
    text:
        'Whoever is consistent in remembering Allah, Allah will keep him firm.',
    source: 'Ibn al-Qayyim',
  ),
  HomeInsightQuote(
    text:
        'Do not belittle any good deed, even meeting your brother with a cheerful face.',
    source: 'Hadith — Muslim',
  ),
  HomeInsightQuote(
    text: 'Verily, with every hardship comes ease. So rise, and do not tire.',
    source: 'Quran 94:5–6',
  ),
  HomeInsightQuote(
    text:
        'A moment of sincere dhikr outweighs gold spent in charity without presence of heart.',
    source: 'Daily Reminder',
  ),
];
