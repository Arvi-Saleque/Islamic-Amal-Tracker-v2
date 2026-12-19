import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/theme/app_tones.dart';
import 'app_shortcuts.dart';

/// A rounded square filled with [tone]'s gradient and an icon on it.
class ToneIconBadge extends StatelessWidget {
  const ToneIconBadge({
    required this.tone,
    required this.icon,
    super.key,
    this.size = 48,
  });

  final AppTone tone;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: tone.gradient,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: tone.solid.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: tone.onSolid, size: size * 0.5),
    );
  }
}

/// A thin progress bar in [tone]; [value] 0..1.
class ToneProgressBar extends StatelessWidget {
  const ToneProgressBar({
    required this.tone,
    required this.value,
    super.key,
    this.width,
  });

  final AppTone tone;
  final double value;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: width,
      height: 5,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 5,
          backgroundColor: tone.solid.withValues(alpha: dark ? 0.24 : 0.16),
          valueColor: AlwaysStoppedAnimation(tone.solid),
        ),
      ),
    );
  }
}

/// The raised card the quick actions and the More groups sit on: the
/// theme's raised surface, a hairline and a soft shadow (light themes) or a
/// border (dark themes).
class ToneSurfaceCard extends StatelessWidget {
  const ToneSurfaceCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(10),
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.elevatedCardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: dark
              ? tokens.borderColor
              : tokens.textPrimary.withValues(alpha: 0.06),
        ),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ]),
      ),
      child: child,
    );
  }
}

/// One of Home's quick actions: the badge, the name, the live status in
/// the tone's ink and, when the place has one, a small progress bar.
class ShortcutGridCell extends ConsumerWidget {
  const ShortcutGridCell({required this.shortcut, super.key});

  final AppShortcut shortcut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tone = tokens.tones.of(shortcut.toneGroup);
    final status = watchShortcutStatus(ref, l10n, shortcut);
    final label = shortcut.label(l10n);
    final text = status.text;
    return Semantics(
      button: true,
      label: text == null || text.isEmpty ? label : '$label, $text',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openShortcut(context, ref, shortcut),
        borderRadius: BorderRadius.circular(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ToneIconBadge(tone: tone, icon: shortcut.icon, size: 54),
                    if (status.highlight)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: tone.solid,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: tokens.elevatedCardBackground,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    height: 1.25,
                  ),
                ),
                if (text != null && text.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    text,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: tone.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      height: 1.25,
                    ),
                  ),
                ],
                if (status.progress != null) ...[
                  const SizedBox(height: 6),
                  ToneProgressBar(
                    tone: tone,
                    value: status.progress!,
                    width: 36,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One place on the More page: a tinted tile in [group]'s tone with the
/// badge, the name, the live status and its progress. [wide] lays it out
/// in a row across the card (used when a group has an odd count).
class ShortcutGroupTile extends ConsumerWidget {
  const ShortcutGroupTile({
    required this.shortcut,
    required this.group,
    super.key,
    this.wide = false,
  });

  final AppShortcut shortcut;
  final AppToneGroup group;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tone = tokens.tones.of(group);
    final status = watchShortcutStatus(ref, l10n, shortcut);
    final label = shortcut.label(l10n);
    final text = status.text;
    final hasText = text != null && text.isNotEmpty;

    final title = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: textTheme.titleSmall?.copyWith(
        color: tokens.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: wide ? 16 : 15,
        height: 1.3,
      ),
    );
    final statusText = hasText
        ? Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: tone.ink,
              fontWeight: FontWeight.w600,
              fontSize: wide ? 14 : 13,
              height: 1.3,
            ),
          )
        : null;

    final Widget content;
    if (wide) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ToneIconBadge(tone: tone, icon: shortcut.icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, ?statusText],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
            ],
          ),
          if (status.progress != null) ...[
            const SizedBox(height: 12),
            ToneProgressBar(tone: tone, value: status.progress!),
          ],
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ToneIconBadge(tone: tone, icon: shortcut.icon, size: 46),
          const SizedBox(height: 12),
          title,
          if (statusText != null) ...[const SizedBox(height: 2), statusText],
          if (status.progress != null) ...[
            const SizedBox(height: 10),
            ToneProgressBar(tone: tone, value: status.progress!, width: 64),
          ],
        ],
      );
    }

    return Semantics(
      button: true,
      label: hasText ? '$label, $text' : label,
      excludeSemantics: true,
      child: Material(
        color: tone.tint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: tone.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openShortcut(context, ref, shortcut),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(padding: const EdgeInsets.all(14), child: content),
          ),
        ),
      ),
    );
  }
}
