import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../utils/dua_search_helper.dart';

class SearchHighlightText extends StatelessWidget {
  const SearchHighlightText({
    required this.text,
    this.searchQuery,
    this.style,
    this.highlightColor,
    this.highlightTextColor,
    super.key,
  });

  final String text;
  final String? searchQuery;
  final TextStyle? style;
  final Color? highlightColor;
  final Color? highlightTextColor;

  @override
  Widget build(BuildContext context) {
    if (searchQuery == null || searchQuery!.trim().isEmpty || text.isEmpty) {
      return Text(text, style: style);
    }

    final terms = DuaSearchHelper.getSearchTermsForQuery(searchQuery!);
    if (terms.isEmpty) {
      return Text(text, style: style);
    }

    // We only care about terms that are actually present in the text (case-insensitive)
    final textLower = text.toLowerCase();
    
    // Find all matches for all terms
    final matches = <_Match>[];
    for (final term in terms) {
      if (term.isEmpty) continue;
      int index = 0;
      while (true) {
        final matchIndex = textLower.indexOf(term, index);
        if (matchIndex == -1) break;
        matches.add(_Match(matchIndex, matchIndex + term.length));
        index = matchIndex + term.length;
      }
    }

    if (matches.isEmpty) {
      return Text(text, style: style);
    }

    // Sort and merge overlapping matches
    matches.sort((a, b) => a.start.compareTo(b.start));
    final merged = <_Match>[matches.first];
    for (int i = 1; i < matches.length; i++) {
      final last = merged.last;
      final current = matches[i];
      if (current.start <= last.end) {
        if (current.end > last.end) {
          merged[merged.length - 1] = _Match(last.start, current.end);
        }
      } else {
        merged.add(current);
      }
    }

    final spans = <TextSpan>[];
    int currentIndex = 0;
    
    final hColor = highlightColor ?? context.tokens.dua.withValues(alpha: 0.3);
    final hTextColor = highlightTextColor ?? context.tokens.textPrimary;
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    final highlightStyle = baseStyle.copyWith(
      backgroundColor: hColor,
      color: hTextColor,
    );

    for (final match in merged) {
      if (match.start > currentIndex) {
        spans.add(TextSpan(text: text.substring(currentIndex, match.start)));
      }
      spans.add(TextSpan(
        text: text.substring(match.start, match.end),
        style: highlightStyle,
      ));
      currentIndex = match.end;
    }

    if (currentIndex < text.length) {
      spans.add(TextSpan(text: text.substring(currentIndex)));
    }

    return RichText(
      text: TextSpan(
        style: baseStyle,
        children: spans,
      ),
    );
  }
}

class _Match {
  final int start;
  final int end;
  _Match(this.start, this.end);
}
