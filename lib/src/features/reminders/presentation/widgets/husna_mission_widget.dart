import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/asmaul_husna_data.dart';

class HusnaMissionWidget extends StatefulWidget {
  final int targetCount;
  final VoidCallback onComplete;
  final Future<bool> Function(int progress)? onActivity;
  final int initialProgress;

  const HusnaMissionWidget({
    required this.targetCount,
    required this.onComplete,
    this.onActivity,
    this.initialProgress = 0,
    super.key,
  });

  @override
  State<HusnaMissionWidget> createState() => _HusnaMissionWidgetState();
}

class _HusnaMissionWidgetState extends State<HusnaMissionWidget> {
  late HusnaName _correctHusna;
  late List<String> _options;
  int? _selectedIndex;
  bool _showError = false;
  late int _progress;
  bool _isReporting = false;

  @override
  void initState() {
    super.initState();
    _progress = widget.initialProgress;
    _generateQuiz();
  }

  void _generateQuiz() {
    final random = Random();
    final list = List<HusnaName>.from(asmaulHusnaList)..shuffle(random);

    _correctHusna = list.first;

    final wrongOptions = list.skip(1).take(3).map((e) => e.meaningBn).toList();
    _options = [...wrongOptions, _correctHusna.meaningBn]..shuffle(random);
    _selectedIndex = null;
    _showError = false;
  }

  Future<void> _handleSelection(int index) async {
    if (_selectedIndex != null || _isReporting) return;

    setState(() {
      _selectedIndex = index;
    });

    if (_options[index] == _correctHusna.meaningBn) {
      if (widget.onActivity != null) {
        setState(() => _isReporting = true);
        final proposedProgress = _progress + 1;
        final success = await widget.onActivity!(proposedProgress);
        if (!mounted) return;
        setState(() => _isReporting = false);
        if (!success) {
          setState(() {
            _selectedIndex = null;
          });
          return;
        }
      }

      setState(() {
        _showError = false;
        _progress++;
      });

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          if (_progress >= widget.targetCount) {
            widget.onComplete();
          } else {
            setState(() {
              _generateQuiz();
            });
          }
        }
      });
    } else {
      setState(() {
        _showError = true;
      });
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          setState(() {
            _selectedIndex = null;
            _showError = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final currentStep = AppTimeFormatter.localizeDigits(
      (_progress + 1).toString(),
      l10n.localeName,
    );
    final totalSteps = AppTimeFormatter.localizeDigits(
      widget.targetCount.toString(),
      l10n.localeName,
    );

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
          Icon(Icons.menu_book_rounded, size: 48, color: tokens.primaryAccent),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.husnaMissionProgress(currentStep, totalSteps),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.husnaMissionPrompt,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: tokens.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.lg,
              horizontal: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: tokens.primaryAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                Text(
                  _correctHusna.arabic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontSize: 32,
                    height: 1.5,
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _correctHusna.transliteration,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ...List.generate(_options.length, (index) {
            final isSelected = _selectedIndex == index;
            final isCorrect = _options[index] == _correctHusna.meaningBn;

            Color buttonColor = tokens.pageBackground;
            Color borderColor = tokens.outlineSubtle;
            Color textColor = tokens.textPrimary;

            if (isSelected) {
              if (isCorrect) {
                buttonColor = tokens.success.withValues(alpha: 0.1);
                borderColor = tokens.success;
                textColor = tokens.success;
              } else if (_showError) {
                buttonColor = tokens.dangerColor.withValues(alpha: 0.1);
                borderColor = tokens.dangerColor;
                textColor = tokens.dangerColor;
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InkWell(
                onTap: _selectedIndex == null
                    ? () => _handleSelection(index)
                    : null,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: buttonColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    _options[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
