import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/chips/premium_segmented_control.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_topics.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_range_picker.dart';

/// "বিষয় অনুযায়ী আয়াত": the Quranic dua book's ayahs by topic (ধৈর্য,
/// ক্ষমা, ভরসা...), duas or messages, narrowed to the surah and ayahs
/// picked above. A card opens its ayahs in the reader.
class QuranTopicSection extends StatefulWidget {
  const QuranTopicSection({
    required this.ayahs,
    required this.selection,
    required this.onOpen,
    super.key,
  });

  final List<QuranTopicAyah> ayahs;
  final QuranRangeSelection selection;
  final ValueChanged<QuranRange> onOpen;

  @override
  State<QuranTopicSection> createState() => _QuranTopicSectionState();
}

class _QuranTopicSectionState extends State<QuranTopicSection> {
  static const _page = 20;

  String? _topic;
  QuranTopicKind? _kind;
  int _shown = _page;

  @override
  void didUpdateWidget(QuranTopicSection old) {
    super.didUpdateWidget(old);
    if (old.selection != widget.selection) _shown = _page;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bangla = context.isBangla;
    final sel = widget.selection;
    final options = quranTopicOptions(widget.ayahs);
    final found = filterQuranTopics(
      widget.ayahs,
      surah: sel.surah,
      from: sel.from,
      to: sel.to,
      topicKey: _topic,
      kind: _kind,
    );
    final count = context.qn(found.length);
    final countText = found.isEmpty
        ? l10n.quranTopicNone
        : sel.surah == null
        ? l10n.quranTopicCount(count)
        : l10n.quranTopicCountIn(_place(context, sel), count);

    Widget chip(String? key, String label) {
      final on = _topic == key;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
        child: ChoiceChip(
          label: Text(label),
          selected: on,
          showCheckmark: false,
          selectedColor: tokens.quranAccent,
          backgroundColor: tokens.cardBackground,
          side: BorderSide(color: on ? tokens.quranAccent : tokens.borderColor),
          labelStyle: TextStyle(
            color: on ? tokens.quranOnAccent : tokens.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) => setState(() {
            _topic = key;
            _shown = _page;
          }),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.quranTopicsTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                l10n.quranTopicsSubtitle(context.qn(widget.ayahs.length)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Row(
            children: [
              chip(null, l10n.quranAllTopics),
              for (final o in options) chip(o.key, bangla ? o.bn : o.en),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: PremiumSegmentedControl<QuranTopicKind?>(
            value: _kind,
            accent: tokens.quranAccent,
            options: [
              PremiumSegmentedOption(value: null, label: l10n.quranKindAll),
              PremiumSegmentedOption(
                value: QuranTopicKind.dua,
                label: l10n.quranKindDua,
              ),
              PremiumSegmentedOption(
                value: QuranTopicKind.message,
                label: l10n.quranKindMessage,
              ),
            ],
            onChanged: (v) => setState(() {
              _kind = v;
              _shown = _page;
            }),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          margin: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: tokens.quranSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            countText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.quranInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final a in found.take(_shown))
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              0,
              tokens.pagePadding,
              AppSpacing.sm,
            ),
            child: _TopicCard(ayah: a, onTap: () => widget.onOpen(a.range)),
          ),
        if (found.length > _shown)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: OutlinedButton(
              onPressed: () => setState(() => _shown += _page),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                l10n.quranShowMore(
                  context.qn((found.length - _shown).clamp(0, _page)),
                ),
              ),
            ),
          ),
      ],
    );
  }

  static String _place(BuildContext context, QuranRangeSelection sel) {
    final name = context.surahName(sel.surah!);
    final from = sel.from;
    if (from == null) return name;
    final to = sel.to ?? from;
    return from == to
        ? '$name ${context.qn(from)}'
        : '$name ${context.qn(from)}-${context.qn(to)}';
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.ayah, required this.onTap});

  final QuranTopicAyah ayah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bangla = context.isBangla;
    final r = ayah.range;
    final ref = r.isSingleAyah
        ? '${context.surahName(r.start.surah)} ${context.qn(r.start.ayah)}'
        : '${context.surahName(r.start.surah)} '
              '${context.qn(r.start.ayah)}-${context.qn(r.end.ayah)}';
    final heading = ayah.heading(bangla: bangla);
    final note = ayah.context(bangla: bangla);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    ref,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: tokens.quranInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.quranSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ayah.topic(bangla: bangla),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tokens.quranInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (heading.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  heading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
