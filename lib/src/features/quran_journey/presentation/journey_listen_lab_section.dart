import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../quran/data/quran_reader_store.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/data/quran_translation_repository.dart';
import '../../quran/domain/quran_models.dart';
import '../../quran/presentation/quran_l10n.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../application/journey_audio.dart';
import '../application/journey_controller.dart';
import '../domain/journey_active_time.dart';
import '../lock/quran_lock_snapshot_builder.dart';

/// J3 on the developer page: the journey's recitation on the shared
/// player and a listen-along view that follows it.
class JourneyListenLabSection extends ConsumerStatefulWidget {
  const JourneyListenLabSection({super.key});

  @override
  ConsumerState<JourneyListenLabSection> createState() =>
      _JourneyListenLabSectionState();
}

class _JourneyListenLabSectionState
    extends ConsumerState<JourneyListenLabSection> {
  bool _follow = true;
  QuranRef? _browsing;
  String? _message;

  Future<void> _listen() async {
    final audio = ref.read(journeyAudioProvider.notifier);
    final bangla = context.isBangla;
    var r = await audio.listen(bangla: bangla);
    if (r == JourneyListenResult.conflict && mounted) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Something else is playing'),
          content: const Text(
            'Replace it with today\'s journey? Its place stays saved in the player.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep it'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Play the journey'),
            ),
          ],
        ),
      );
      if (yes == true) r = await audio.listen(bangla: bangla, force: true);
    }
    if (mounted) setState(() => _message = r.name);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final audio = ref.watch(journeyAudioProvider);
    final view = ref.watch(journeyControllerProvider);
    final notifier = ref.read(journeyAudioProvider.notifier);
    final data = ref.watch(quranDataProvider).value;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final shown = ref.watch(quranShownTranslationsProvider);
    final live = view.live;
    final listening = live != null && journeyIsListening(live.mode);
    final followed = _follow ? audio.playingRef : _browsing;
    final shownRef =
        followed ?? _browsing ?? audio.playingRef ?? live?.position;

    Widget? ayahView;
    if (data != null && shownRef != null) {
      final family = prefs.effectiveFont.family;
      final i = data.indexOf(shownRef);
      final translation = prefs.translationsOff || shown.isEmpty
          ? null
          : quranLockPlainTranslation(shown.first.textAt(i));
      ayahView = Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$shownRef${shownRef == audio.playingRef ? ' · reciting' : ''}',
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              QuranArabicText.displayTextFor(data.text(shownRef), family),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.textPrimary,
                fontFamily: family,
                fontSize: prefs.fontSizeOr(app),
                height: prefs.lineHeightOr(app),
              ),
            ),
            if (translation != null) ...[
              const SizedBox(height: 12),
              Text(
                translation,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: prefs.translationSize ?? app.effective.banglaSize,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'J3 · listening & listen-along',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'attached ${audio.attached} · last heard ${audio.lastHeard ?? '-'}'
          '${audio.stoppedAtTarget ? ' · STOPPED AT TARGET' : ''}'
          '${audio.takenOver ? ' · another playback took the player' : ''}'
          '${_message == null ? '' : ' · $_message'}',
          style: TextStyle(color: tokens.textPrimary, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => unawaited(_listen()),
              child: const Text('Listen to today'),
            ),
            if (audio.stoppedAtTarget)
              FilledButton(
                onPressed: () => unawaited(notifier.extendAndContinue()),
                child: const Text('Go on'),
              ),
            if (audio.attached)
              OutlinedButton(
                onPressed: () => unawaited(notifier.stop()),
                child: const Text('Stop listening'),
              ),
            if (listening)
              OutlinedButton(
                onPressed: () async {
                  await notifier.stop();
                  await ref.read(journeyControllerProvider.notifier).finish();
                },
                child: const Text('Finish session'),
              ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Follow the recitation'),
          value: _follow,
          onChanged: (v) => setState(() {
            _follow = v;
            _browsing = v ? null : shownRef;
          }),
        ),
        if (!_follow && data != null && shownRef != null)
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => setState(
                  () => _browsing = data.refAt(
                    (data.indexOf(shownRef) - 1).clamp(0, data.ayahCount - 1),
                  ),
                ),
                child: const Text('‹'),
              ),
              OutlinedButton(
                onPressed: () => setState(
                  () => _browsing = data.refAt(
                    (data.indexOf(shownRef) + 1).clamp(0, data.ayahCount - 1),
                  ),
                ),
                child: const Text('›'),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _follow = true;
                  _browsing = null;
                }),
                child: const Text('Back to the recitation'),
              ),
            ],
          ),
        ?ayahView,
      ],
    );
  }
}
