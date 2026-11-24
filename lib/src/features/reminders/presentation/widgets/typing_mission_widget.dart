import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';

class TypingMissionWidget extends StatefulWidget {
  final VoidCallback onComplete;
  final Future<bool> Function(String?, int?)? onActivity;
  final String? testTargetText; // For deterministic testing

  const TypingMissionWidget({
    required this.onComplete,
    this.onActivity,
    this.testTargetText,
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

  /// How each sentence reads in Bangla letters, shown under it in the Bangla
  /// app. The typing stays in English letters, which every keyboard has.
  static const Map<String, String> _banglaReading = {
    "Subhanallahi wa bihamdihi, Subhanallahil Azim":
        'সুবহানাল্লাহি ওয়া বিহামদিহি, সুবহানাল্লাহিল আযিম',
    "La hawla wa la quwwata illa billahil aliyyil azim":
        'লা হাওলা ওয়া লা কুওয়াতা ইল্লা বিল্লাহিল আলিয়্যিল আযিম',
    "Hasbunallahu wa ni'mal wakeel ni'mal mawla wa ni'man naseer":
        'হাসবুনাল্লাহু ওয়া নি‘মাল ওয়াকিল, নি‘মাল মাওলা ওয়া নি‘মান নাসির',
    "Radhitu billahi Rabba, wa bil Islami dina, wa bi Muhammadin nabiya":
        'রাদিতু বিল্লাহি রব্বা, ওয়া বিল ইসলামি দিনা, ওয়া বি মুহাম্মাদিন নাবিয়্যা',
    "Allahumma inni as'aluka ilman nafi'an, wa rizqan tayyiban":
        'আল্লাহুম্মা ইন্নি আসআলুকা ইলমান নাফি‘আন, ওয়া রিযকান তাইয়্যিবান',
  };

  late final String _targetText;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _inputScrollController = ScrollController();

  String? _lastAcceptedNormalizedValue;
  bool _isReporting = false;
  bool _verificationFailed = false;

  @override
  void initState() {
    super.initState();
    _targetText =
        widget.testTargetText ?? (List.from(_sentences)..shuffle()).first;
    // Add listener to ensure UI rebuilds on every keystroke
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) {
      if (_verificationFailed) {
        setState(() => _verificationFailed = false);
      } else {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _inputScrollController.dispose();
    super.dispose();
  }

  String? _latestPendingValue;

  Future<void> _checkText(String value) async {
    _latestPendingValue = value;
    if (_isReporting) return;
    _processQueue();
  }

  void _retryVerification() {
    setState(() => _verificationFailed = false);
    _checkText(_controller.text);
  }

  Future<void> _processQueue() async {
    if (!mounted || _isReporting) return;

    while (_latestPendingValue != null) {
      if (!mounted) return;
      setState(() {
        _isReporting = true;
        _verificationFailed = false;
      });

      final value = _latestPendingValue!;
      _latestPendingValue = null;

      final normalizedTarget = _normalize(_targetText);
      final normalizedValue = _normalize(value);

      if (normalizedValue == normalizedTarget) {
        if (widget.onActivity != null) {
          final success = await widget.onActivity!(value, 100);
          if (!mounted) return;
          if (!success) {
            setState(() {
              _verificationFailed = true;
              _isReporting = false;
            });
            return;
          }
        }

        if (!mounted) return;
        widget.onComplete();
        return;
      } else {
        final isPrefix = normalizedTarget.startsWith(normalizedValue);

        if (isPrefix &&
            normalizedValue.isNotEmpty &&
            normalizedValue != _lastAcceptedNormalizedValue) {
          final progress =
              ((normalizedValue.length / normalizedTarget.length) * 100)
                  .toInt();
          if (widget.onActivity != null) {
            final success = await widget.onActivity!(value, progress);
            if (!mounted) return;
            if (success) {
              _lastAcceptedNormalizedValue = normalizedValue;
            } else {
              setState(() {
                _verificationFailed = true;
                _isReporting = false;
              });
              return;
            }
          } else {
            _lastAcceptedNormalizedValue = normalizedValue;
          }
        }
      }
    }

    if (mounted) setState(() => _isReporting = false);
  }

  String _normalize(String input) {
    return input.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    // Derive error state dynamically to guarantee UI consistency
    final normalizedTarget = _normalize(_targetText);
    final normalizedValue = _normalize(_controller.text);
    final isComplete = normalizedValue == normalizedTarget;
    final isPrefix = normalizedTarget.startsWith(normalizedValue);
    final hasError = normalizedValue.isNotEmpty && !isPrefix && !isComplete;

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
          Icon(Icons.keyboard_outlined, size: 48, color: tokens.primaryAccent),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.typingMissionTitle,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.typingMissionPrompt,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: tokens.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Target text — scrollable so very long texts don't overflow
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 100),
            child: Scrollbar(
              child: SingleChildScrollView(
                child: Container(
                  width: double.infinity,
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
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (l10n.localeName == 'bn' &&
              _banglaReading[_targetText] != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _banglaReading[_targetText]!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: tokens.textMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          // Input field — multi-line so typed text always stays visible
          TextField(
            controller: _controller,
            scrollController: _inputScrollController,
            onChanged: _checkText,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            maxLines: 3,
            minLines: 2,
            style: TextStyle(
              fontSize: 16,
              color: hasError ? tokens.dangerColor : tokens.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: l10n.typingMissionInputHint,
              filled: true,
              fillColor: hasError
                  ? tokens.dangerColor.withValues(alpha: 0.1)
                  : tokens.pageBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? tokens.dangerColor : Colors.transparent,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? tokens.dangerColor : Colors.transparent,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? tokens.dangerColor : tokens.primaryAccent,
                  width: 2,
                ),
              ),
            ),
          ),
          // Inline error hint
          if (hasError) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(Icons.error_outline, size: 14, color: tokens.dangerColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.typingMissionIncorrectHint,
                    style: TextStyle(fontSize: 12, color: tokens.dangerColor),
                  ),
                ),
              ],
            ),
          ] else if (_verificationFailed) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: Colors.orange,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.typingMissionVerificationFailed,
                    style: const TextStyle(fontSize: 12, color: Colors.orange),
                  ),
                ),
                TextButton(
                  onPressed: _isReporting ? null : _retryVerification,
                  child: Text(l10n.typingMissionRetryVerification),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
