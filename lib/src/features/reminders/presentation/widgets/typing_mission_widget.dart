import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';

class TypingMissionWidget extends StatefulWidget {
  final VoidCallback onComplete;

  const TypingMissionWidget({
    required this.onComplete,
    super.key,
  });

  @override
  State<TypingMissionWidget> createState() => _TypingMissionWidgetState();
}

class _TypingMissionWidgetState extends State<TypingMissionWidget> {
  static const List<String> _sentences = [
    "Subhanallahi wa bihamdihi, Subhanallahil Azim",
    "La hawla wa la quwwata illa billahil aliyyil azim",
    "Hasbunallahu wa ni'mal wakeel ni'mal mawla wa ni'man naseer",
    "Radhitu billahi Rabba, wa bil Islami dina, wa bi Muhammadin nabiya",
    "Allahumma inni as'aluka ilman nafi'an, wa rizqan tayyiban",
  ];

  late final String _targetText;
  final TextEditingController _controller = TextEditingController();
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _targetText = (List.from(_sentences)..shuffle()).first;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _checkText(String value) {
    // Normalize both strings: lowercase and trim extra spaces
    final normalizedTarget = _normalize(_targetText);
    final normalizedValue = _normalize(value);

    if (normalizedValue == normalizedTarget) {
      setState(() {
        _hasError = false;
      });
      widget.onComplete();
    } else {
      setState(() {
        _hasError = !normalizedTarget.startsWith(normalizedValue);
      });
    }
  }

  String _normalize(String input) {
    return input.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: tokens.textPrimary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.keyboard_outlined,
            size: 48,
            color: tokens.primaryAccent,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Typing Mission',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Type the exact text below to dismiss the alarm:',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: tokens.primaryAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              _targetText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _controller,
            onChanged: _checkText,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            style: TextStyle(
              fontSize: 16,
              color: _hasError ? tokens.dangerColor : tokens.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Type here...',
              filled: true,
              fillColor: _hasError 
                  ? tokens.dangerColor.withValues(alpha: 0.1) 
                  : tokens.pageBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: _hasError ? tokens.dangerColor : Colors.transparent,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: _hasError ? tokens.dangerColor : Colors.transparent,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: _hasError ? tokens.dangerColor : tokens.primaryAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
