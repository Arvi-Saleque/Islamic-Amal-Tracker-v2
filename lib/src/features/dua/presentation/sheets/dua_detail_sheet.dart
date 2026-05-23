import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/dua_repository.dart';
import '../../utils/dua_l10n_helper.dart';
import '../providers/selected_dua_filter_controller.dart';
import '../../utils/dua_icon_helper.dart'; // for duaIconForKey

/// Maps specific seeded Duas to recommended repetition counts.
int getRecommendedCount(String duaId) {
  if (duaId == 'dua_la_ilaha_illa_anta') return 7;
  if (duaId == 'dua_rabbi_zidni_ilma') return 3;
  if (duaId == 'dua_rabbana_atina') return 3;
  if (duaId == 'dua_rabbana_zalamna') return 3;
  return 1; // Default count is 1
}

class DuaDetailSheet extends ConsumerStatefulWidget {
  const DuaDetailSheet({
    required this.entry,
    required this.category,
    required this.state,
    required this.reminder,
    super.key,
  });

  final DuaEntry entry;
  final DuaCategory? category;
  final DuaUserState? state;
  final ReminderRule? reminder;

  @override
  ConsumerState<DuaDetailSheet> createState() => _DuaDetailSheetState();
}

class _DuaDetailSheetState extends ConsumerState<DuaDetailSheet> {
  late final TextEditingController _noteController;
  bool _savingNote = false;

  // Customization Sanctuary states
  double _arabicFontSize = 26.0;
  bool _isIndopak = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.state?.personalNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    setState(() => _savingNote = true);

    await ref
        .read(duaRepositoryProvider)
        .setPersonalNote(
          duaId: widget.entry.id,
          personalNote: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    final states =
        ref.watch(duaStatesProvider).whenOrNull(data: (v) => v) ??
        const <DuaUserState>[];
    final reminders =
        ref.watch(duaReminderRulesProvider).whenOrNull(data: (v) => v) ??
        const <ReminderRule>[];

    DuaUserState? currentState = widget.state;
    for (final s in states) {
      if (s.duaId == widget.entry.id) {
        currentState = s;
        break;
      }
    }

    ReminderRule? currentReminder = widget.reminder;
    for (final r in reminders) {
      if (r.targetId == widget.entry.id) {
        currentReminder = r;
        break;
      }
    }

    final isFavorite = currentState?.isFavorite ?? false;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final hasBangla =
        widget.entry.banglaMeaning != null &&
        widget.entry.banglaMeaning!.isNotEmpty;
    final hasEnglish = widget.entry.englishMeaning.isNotEmpty;
    final hasTransliteration =
        widget.entry.transliteration != null &&
        widget.entry.transliteration!.isNotEmpty;
    final hasBenefit =
        widget.entry.benefitNote != null &&
        widget.entry.benefitNote!.isNotEmpty;
    final hasSource = widget.entry.sourceReference.isNotEmpty;

    final recommendedCount = getRecommendedCount(widget.entry.id);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Top handle and header (Fixed at top)
          _buildHeader(
            context,
            isFavorite,
            currentReminder,
            l10n,
            textTheme,
            colorScheme,
            tokens,
          ),

          // Scrollable Content
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: bottomPadding + AppSpacing.xl,
                top: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 2. Focus Sanctuary Arabic Reading Card
                  FocusSanctuaryCard(
                    arabicText: widget.entry.arabicText,
                    fontSize: _arabicFontSize,
                    isIndopak: _isIndopak,
                    recommendedCount: recommendedCount,
                    onCompleted: () {
                      addDuaToDailyAmal(
                        context,
                        ref,
                        widget.entry,
                        markCompleted: true,
                      );
                    },
                  ),

                  // 3. Sliding Customization Bar
                  _buildCustomizationBar(tokens, colorScheme),
                  const SizedBox(height: AppSpacing.lg),

                  // 4. Meaning section
                  if (hasBangla) ...[
                    _buildSectionTitle(l10n.banglaMeaning, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.banglaMeaning!,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                        height: AppLineHeights.relaxed,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  if (hasEnglish) ...[
                    _buildSectionTitle(l10n.meaning, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.englishMeaning,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                        height: AppLineHeights.relaxed,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // 5. Pronunciation/transliteration
                  if (hasTransliteration) ...[
                    _buildSectionTitle(l10n.transliteration, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.transliteration!,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: AppLineHeights.relaxed,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // 6. Source section
                  if (hasSource) ...[
                    _buildSectionTitle(l10n.source, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.sourceReference,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // 7. Benefit/when-to-read section
                  if (hasBenefit) ...[
                    _buildSectionTitle(l10n.note, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.primaryAccent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppSpacing.md),
                        border: Border.all(
                          color: tokens.primaryAccent.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: tokens.primaryAccent,
                            size: AppIconSizes.md,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              widget.entry.benefitNote!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface,
                                height: AppLineHeights.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  const Divider(),
                  const SizedBox(height: AppSpacing.lg),

                  // 8. Action dock
                  _buildActionDock(
                    context,
                    isFavorite,
                    currentReminder,
                    l10n,
                    tokens,
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // 9. Personal note editor
                  _buildSectionTitle(l10n.personalNote, textTheme, tokens),
                  const SizedBox(height: AppSpacing.sm),
                  PremiumTextField(
                    controller: _noteController,
                    minLines: 2,
                    maxLines: 4,
                    hintText: l10n.addPersonalNote,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(
                      onPressed: _savingNote ? null : _saveNote,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.dua.withValues(alpha: 0.1),
                        foregroundColor: tokens.dua,
                      ),
                      child: _savingNote
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.saveNote),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    TextTheme textTheme,
    AppThemeTokens tokens,
  ) {
    return Text(
      title,
      style: textTheme.titleSmall?.copyWith(
        color: tokens.dua,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildCustomizationBar(
    AppThemeTokens tokens,
    ColorScheme colorScheme,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline_rounded),
                onPressed: () {
                  if (_arabicFontSize > 18) {
                    setState(() => _arabicFontSize -= 2);
                  }
                },
                color: tokens.dua,
                tooltip: DuaL10nHelper.decreaseFontSize(context),
              ),
              Text(
                '${_arabicFontSize.toInt()}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded),
                onPressed: () {
                  if (_arabicFontSize < 40) {
                    setState(() => _arabicFontSize += 2);
                  }
                },
                color: tokens.dua,
                tooltip: DuaL10nHelper.increaseFontSize(context),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () {
              setState(() => _isIndopak = !_isIndopak);
            },
            icon: Icon(
              _isIndopak
                  ? Icons.text_fields_rounded
                  : Icons.font_download_rounded,
              color: tokens.dua,
              size: 18,
            ),
            label: Text(
              _isIndopak
                  ? DuaL10nHelper.indoPak(context)
                  : DuaL10nHelper.uthmani(context),
              style: TextStyle(color: tokens.dua, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isFavorite,
    ReminderRule? currentReminder,
    AppLocalizations l10n,
    TextTheme textTheme,
    ColorScheme colorScheme,
    AppThemeTokens tokens,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PremiumRoundBadge(
                icon: duaIconForKey(widget.category?.iconKey ?? 'menu_book'),
                color: tokens.dua,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.category != null
                          ? DuaL10nHelper.categoryNameById(
                              context,
                              widget.category!.id,
                              widget.category!.name,
                            )
                          : l10n.dua,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.dua,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
                onPressed: () => ref
                    .read(duaRepositoryProvider)
                    .setFavorite(
                      duaId: widget.entry.id,
                      isFavorite: !isFavorite,
                    ),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: tokens.dua,
                ),
              ),
              IconButton(
                tooltip: l10n.reminder,
                onPressed: () => showDuaReminderSheet(
                  context,
                  widget.entry,
                  currentReminder,
                ),
                icon: Icon(
                  currentReminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: tokens.dua,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionDock(
    BuildContext context,
    bool isFavorite,
    ReminderRule? currentReminder,
    AppLocalizations l10n,
    AppThemeTokens tokens,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => ref
                    .read(duaRepositoryProvider)
                    .setFavorite(
                      duaId: widget.entry.id,
                      isFavorite: !isFavorite,
                    ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  side: BorderSide(color: tokens.dua.withValues(alpha: 0.5)),
                  foregroundColor: tokens.dua,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.md),
                  ),
                ),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                label: Text(
                  isFavorite ? l10n.removeFavorite : l10n.favorite,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => showDuaReminderSheet(
                  context,
                  widget.entry,
                  currentReminder,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  side: BorderSide(color: tokens.dua.withValues(alpha: 0.5)),
                  foregroundColor: tokens.dua,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.md),
                  ),
                ),
                icon: Icon(
                  currentReminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                ),
                label: Text(
                  l10n.reminder,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton.icon(
          onPressed: () => addDuaToDailyAmal(context, ref, widget.entry),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.dua,
            foregroundColor: colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.md),
            ),
          ),
          icon: const Icon(Icons.playlist_add_check_rounded),
          label: Text(
            l10n.addDuaToDailyAmal,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// An immersive Focus Sanctuary Card displaying the Arabic scripture.
/// Includes support for dynamic haptic repeat counts (Tasbih counter) and tap ripple waves.
class FocusSanctuaryCard extends StatefulWidget {
  const FocusSanctuaryCard({
    required this.arabicText,
    required this.fontSize,
    required this.isIndopak,
    required this.recommendedCount,
    required this.onCompleted,
    super.key,
  });

  final String arabicText;
  final double fontSize;
  final bool isIndopak;
  final int recommendedCount;
  final VoidCallback onCompleted;

  @override
  State<FocusSanctuaryCard> createState() => _FocusSanctuaryCardState();
}

class _FocusSanctuaryCardState extends State<FocusSanctuaryCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _rippleController;
  int _tapCount = 0;
  bool _burstActive = false;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _rippleController.dispose();
    super.dispose();
  }

  void _onTapCounter() {
    if (_burstActive) return;

    HapticFeedback.mediumImpact();
    _rippleController.forward(from: 0.0);

    setState(() {
      _tapCount++;
    });

    if (_tapCount >= widget.recommendedCount) {
      // Completed!
      setState(() {
        _burstActive = true;
      });
      HapticFeedback.heavyImpact();
      widget.onCompleted();

      // Reset count after a short delay to let user see success state
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() {
            _tapCount = 0;
            _burstActive = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final goldColor = tokens.warning;
    final onPrimary = colorScheme.onPrimary;

    // emulates Indopak bold style vs elegant Uthmani style fallback
    final baseArabicStyle = TextStyle(
      fontSize: widget.fontSize,
      fontWeight: widget.isIndopak ? FontWeight.w900 : FontWeight.w700,
      height: widget.isIndopak ? 2.1 : 1.7,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Premium Sanctuary background with radial glow
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              widget.recommendedCount > 1
                  ? 52.0
                  : AppSpacing
                        .lg, // padding at bottom for Tasbih Counter if active
            ),
            decoration: BoxDecoration(
              color: _burstActive
                  ? goldColor.withValues(alpha: 0.08)
                  : tokens.dua.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(
                color: _burstActive
                    ? goldColor.withValues(alpha: 0.5)
                    : tokens.dua.withValues(alpha: 0.15),
                width: _burstActive ? 2.0 : 1.0,
              ),
              gradient: RadialGradient(
                colors: _burstActive
                    ? [
                        goldColor.withValues(alpha: 0.18),
                        goldColor.withValues(alpha: 0.02),
                      ]
                    : [
                        tokens.dua.withValues(alpha: 0.10),
                        tokens.dua.withValues(alpha: 0.01),
                      ],
                center: Alignment.center,
                radius: 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox.shrink(),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: widget.arabicText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(DuaL10nHelper.copied(context)),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.copy_rounded,
                        size: AppIconSizes.sm,
                        color: tokens.dua,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: DuaL10nHelper.copyArabic(context),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: baseArabicStyle.copyWith(color: colorScheme.onSurface),
                  child: Text(
                    widget.arabicText,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                  ),
                ),
              ],
            ),
          ),

          // 2. Tap Ripple overlay
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _rippleController,
                builder: (context, child) {
                  if (!_rippleController.isAnimating) {
                    return const SizedBox.shrink();
                  }
                  return Center(
                    child: FractionallySizedBox(
                      widthFactor: _rippleController.value * 2.5,
                      heightFactor: _rippleController.value * 2.5,
                      child: RippleAnimation(
                        value: _rippleController.value,
                        color: _burstActive ? goldColor : tokens.dua,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. Golden burst shine overlay upon completion
          if (_burstActive)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    boxShadow: [
                      BoxShadow(
                        color: goldColor.withValues(alpha: 0.12),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. Ripple Tasbih Counter Orb floating at bottom center
          if (widget.recommendedCount > 1)
            Positioned(
              bottom: 12,
              child: GestureDetector(
                onTap: _onTapCounter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _burstActive ? goldColor : tokens.dua,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: (_burstActive ? goldColor : tokens.dua)
                            .withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _burstActive
                            ? Icons.check_circle_rounded
                            : Icons.fingerprint_rounded,
                        color: onPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _burstActive
                            ? DuaL10nHelper.complete(context)
                            : '$_tapCount / ${widget.recommendedCount}',
                        style: TextStyle(
                          color: onPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Helper animation widget drawing expanding rings in the background on tap.
class RippleAnimation extends StatelessWidget {
  const RippleAnimation({required this.value, required this.color, super.key});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: (1.0 - value).clamp(0.0, 1.0),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: 0.35),
            width: 2.0 + (value * 8.0),
          ),
          color: color.withValues(alpha: 0.05 + (0.15 * (1.0 - value))),
        ),
      ),
    );
  }
}

Future<void> showDuaDetailSheet(
  BuildContext context,
  DuaEntry entry,
  DuaCategory? category,
  DuaUserState? state,
  ReminderRule? reminder,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DuaDetailSheet(
      entry: entry,
      category: category,
      state: state,
      reminder: reminder,
    ),
  );
}

Future<void> showDuaReminderSheet(
  BuildContext context,
  DuaEntry entry,
  ReminderRule? reminder,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (context) => ReminderSheet(
      targetType: ReminderTargetType.duaEntry,
      targetId: entry.id,
      title: entry.title,
      accentColor: context.tokens.dua,
      icon: Icons.notifications_active_outlined,
      reminder: reminder,
    ),
  );
}

Future<void> addDuaToDailyAmal(
  BuildContext context,
  WidgetRef ref,
  DuaEntry entry, {
  bool markCompleted = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final trackerRepo = ref.read(trackerRepositoryProvider);
  final result = await trackerRepo.addDuaToDailyAmal(entry);

  if (markCompleted) {
    await trackerRepo.setDailyAmalCompletion(
      trackerItemId: result.trackerItemId,
      date: DateTime.now(),
      isCompleted: true,
    );
  }

  if (!context.mounted) {
    return;
  }

  messenger.showSnackBar(
    SnackBar(
      content: Text(
        result.wasCreated
            ? l10n.duaAddedToDailyAmal
            : l10n.duaAlreadyInDailyAmal,
      ),
    ),
  );
}
