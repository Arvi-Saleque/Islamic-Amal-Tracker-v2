import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../utils/dua_search_helper.dart';

class HighlightRange {
  final int start;
  final int end;
  HighlightRange(this.start, this.end);
}

/// A highly reusable widget that renders text with matching search terms
/// (including phonetic aliases) highlighted in a glowing brand color.
class DuaHighlightText extends StatelessWidget {
  const DuaHighlightText({
    required this.text,
    required this.searchQuery,
    required this.style,
    super.key,
    this.highlightStyle,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.textDirection,
  });

  final String text;
  final String searchQuery;
  final TextStyle style;
  final TextStyle? highlightStyle;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final baseStyle = style;

    // Default highlight style: semi-transparent glowing brand background with bold font
    final defaultHighlight = baseStyle.copyWith(
      backgroundColor: tokens.dua.withValues(alpha: 0.15),
      color: tokens.dua,
      fontWeight: FontWeight.w700,
    );

    final finalHighlightStyle = highlightStyle ?? defaultHighlight;

    if (searchQuery.trim().isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        textDirection: textDirection,
      );
    }

    // Get all expanded search terms (e.g. if query is 'sokal', terms will include 'morning', 'সকাল')
    final terms = DuaSearchHelper.getSearchTermsForQuery(searchQuery);
    if (terms.isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        textDirection: textDirection,
      );
    }

    // 1. Find all match ranges for each term by building an index map
    // This allows us to map normalized text (where diacritics/extra spaces are removed)
    // back to the original string indices.
    final List<HighlightRange> ranges = [];
    final List<int> originalIndices = [];
    final StringBuffer normalizedTextBuf = StringBuffer();
    const mapBnToEn = {
      '০': '0',
      '১': '1',
      '২': '2',
      '৩': '3',
      '৪': '4',
      '৫': '5',
      '৬': '6',
      '৭': '7',
      '৮': '8',
      '৯': '9',
    };

    bool lastWasSpace = false;

    for (int i = 0; i < text.length; i++) {
      String char = text[i];

      // Arabic diacritics and tatweel removal
      if (RegExp(
        r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF\u0640]',
      ).hasMatch(char)) {
        continue;
      }

      // Arabic letter normalization
      if (RegExp(r'[أإآٱ]').hasMatch(char)) {
        char = 'ا';
      } else if (char == 'ى' || char == 'ی') {
        char = 'ي';
      } else if (char == 'ک') {
        char = 'ك';
      }

      // Digit mapping
      if (mapBnToEn.containsKey(char)) char = mapBnToEn[char]!;

      // Lowercase
      char = char.toLowerCase();

      // Whitespace collapsing
      if (RegExp(r'\s').hasMatch(char)) {
        if (lastWasSpace) continue; // Skip extra space
        char = ' ';
        lastWasSpace = true;
      } else {
        lastWasSpace = false;
      }

      normalizedTextBuf.write(char);
      originalIndices.add(i);
    }

    final normalizedText = normalizedTextBuf.toString();

    for (final rawTerm in terms) {
      final term = DuaSearchHelper.normalizeReference(
        DuaSearchHelper.normalizeArabic(rawTerm),
      ).toLowerCase();
      if (term.isEmpty) continue;

      final isAscii = RegExp(r'^[\x00-\x7F]+$').hasMatch(term);
      if (isAscii) {
        final regexStr = term.length <= 5
            ? '(^|\\b|\\s)(${RegExp.escape(term)})(?=\\b|\\s|\$)'
            : '(^|\\b|\\s)(${RegExp.escape(term)})';
        final matches = RegExp(regexStr).allMatches(normalizedText);
        for (final match in matches) {
          int index = match.start + match.group(1)!.length;
          int startOriginal = originalIndices[index];
          int endOriginal = index + term.length < originalIndices.length
              ? originalIndices[index + term.length]
              : text.length;
          ranges.add(HighlightRange(startOriginal, endOriginal));
        }
      } else {
        int index = normalizedText.indexOf(term);
        while (index != -1) {
          int startOriginal = originalIndices[index];
          int endOriginal = index + term.length < originalIndices.length
              ? originalIndices[index + term.length]
              : text.length;

          ranges.add(HighlightRange(startOriginal, endOriginal));
          index = normalizedText.indexOf(term, index + 1);
        }
      }
    }

    if (ranges.isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        textDirection: textDirection,
      );
    }

    // 2. Sort and merge overlapping/adjacent ranges
    ranges.sort((a, b) => a.start.compareTo(b.start));
    final List<HighlightRange> merged = [];
    HighlightRange current = ranges.first;

    for (int i = 1; i < ranges.length; i++) {
      final next = ranges[i];
      if (next.start <= current.end) {
        // Overlap or touch
        if (next.end > current.end) {
          current = HighlightRange(current.start, next.end);
        }
      } else {
        merged.add(current);
        current = next;
      }
    }
    merged.add(current);

    // 3. Build the TextSpans
    final List<TextSpan> spans = [];
    int currentPos = 0;

    for (final range in merged) {
      // Add text before highlight
      if (range.start > currentPos) {
        spans.add(
          TextSpan(
            text: text.substring(currentPos, range.start),
            style: baseStyle,
          ),
        );
      }
      // Add highlighted text
      spans.add(
        TextSpan(
          text: text.substring(range.start, range.end),
          style: finalHighlightStyle,
        ),
      );
      currentPos = range.end;
    }

    // Add remaining text
    if (currentPos < text.length) {
      spans.add(TextSpan(text: text.substring(currentPos), style: baseStyle));
    }

    return RichText(
      textAlign: textAlign ?? TextAlign.start,
      textDirection: textDirection,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      text: TextSpan(children: spans),
    );
  }
}
