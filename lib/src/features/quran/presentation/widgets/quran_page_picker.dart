import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_index_tiles.dart';
import 'quran_look.dart';

/// The home's "পৃষ্ঠা" tab: type a page and go, or pick a para and tap one
/// of its pages. The page last read is filled in, with a link to it.
class QuranPagePicker extends StatefulWidget {
  const QuranPagePicker({
    required this.data,
    required this.onOpen,
    this.lastPage,
    super.key,
  });

  final QuranData data;

  /// The page the user last read, if any.
  final int? lastPage;
  final ValueChanged<int> onOpen;

  @override
  State<QuranPagePicker> createState() => _QuranPagePickerState();
}

class _QuranPagePickerState extends State<QuranPagePicker> {
  final _page = TextEditingController();
  late int _juz = _juzOfPage(widget.lastPage) ?? 1;
  bool _badPage = false;

  int? _juzOfPage(int? page) {
    if (page == null || page < 1 || page > widget.data.pages) return null;
    return widget.data.juzAt(widget.data.indexOf(widget.data.pageStart(page)));
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _go() {
    final n = int.tryParse(
      AppNumberFormatter.normalizeDigits(_page.text.trim()),
    );
    if (n == null || n < 1 || n > widget.data.pages) {
      setState(() => _badPage = true);
      return;
    }
    setState(() => _badPage = false);
    FocusScope.of(context).unfocus();
    widget.onOpen(n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final (from, to) = quranJuzPages(widget.data, _juz);
    final labelStyle = theme.textTheme.bodyMedium?.copyWith(
      color: tokens.textSecondary,
    );
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.sm,
        tokens.pagePadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 84,
                height: 52,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(l10n.quranPageNumberField, style: labelStyle),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _page,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.go,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]')),
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onSubmitted: (_) => _go(),
                  decoration: InputDecoration(
                    semanticCounterText: '',
                    hintText: l10n.quranGoToPageHint,
                    errorText: _badPage ? l10n.quranGoToPageHint : null,
                    filled: true,
                    fillColor: tokens.cardBackground,
                    border: border(tokens.borderColor),
                    enabledBorder: border(tokens.borderColor),
                    focusedBorder: border(tokens.quranAccent),
                    constraints: const BoxConstraints(minHeight: 52),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.icon(
                onPressed: _go,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  backgroundColor: tokens.quranAccent,
                  foregroundColor: tokens.quranOnAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                label: Text(l10n.quranGo),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SizedBox(
                width: 84,
                child: Text(l10n.quranJuzField, style: labelStyle),
              ),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _juz,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: tokens.cardBackground,
                    border: border(tokens.borderColor),
                    enabledBorder: border(tokens.borderColor),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  dropdownColor: tokens.cardBackground,
                  items: [
                    for (
                      var j = 1;
                      j <= widget.data.metadata.juzStarts.length;
                      j++
                    )
                      DropdownMenuItem(
                        value: j,
                        child: Text(l10n.quranJuzNumber(context.qn(j))),
                      ),
                  ],
                  onChanged: (j) {
                    if (j != null) setState(() => _juz = j);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.35,
            children: [
              for (var p = from; p <= to; p++)
                _PageCell(
                  page: p,
                  current: p == widget.lastPage,
                  onTap: () => widget.onOpen(p),
                ),
            ],
          ),
          if (widget.lastPage case final last?) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton.icon(
                onPressed: () => widget.onOpen(last),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.textPrimary,
                  minimumSize: const Size(48, 48),
                ),
                icon: Icon(
                  Icons.bookmark_border_rounded,
                  color: tokens.quranInk,
                ),
                label: Text(
                  l10n.quranLastPage(context.qn(last)),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PageCell extends StatelessWidget {
  const _PageCell({
    required this.page,
    required this.current,
    required this.onTap,
  });

  final int page;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: current,
      label: l10n.quranPageNumber(context.qn(page)),
      child: Material(
        color: current ? tokens.quranAccent : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: current ? tokens.quranAccent : tokens.borderColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                context.qn(page),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: current ? tokens.quranOnAccent : tokens.textPrimary,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
