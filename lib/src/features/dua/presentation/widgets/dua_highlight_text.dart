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
      fontWeight: FontWeight.w800,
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

    // 1. Find all match ranges for each term (case insensitive)
    final List<HighlightRange> ranges = [];
    final normalizedText = text.toLowerCase();

    for (final term in terms) {
      if (term.isEmpty) continue;
      int index = normalizedText.indexOf(term);
      while (index != -1) {
        ranges.add(HighlightRange(index, index + term.length));
        index = normalizedText.indexOf(term, index + 1);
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
