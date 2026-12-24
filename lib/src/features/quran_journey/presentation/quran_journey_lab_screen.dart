import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/data/quran_audio_service.dart';
import '../../quran/data/quran_reader_store.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/data/quran_translation_repository.dart';
import '../../quran/domain/quran_models.dart';
import '../../quran/presentation/quran_l10n.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../lock/quran_ayah_artwork.dart';
import '../lock/quran_lock_bridge.dart';
import '../lock/quran_lock_snapshot.dart';
import '../lock/quran_lock_snapshot_builder.dart';
import 'journey_engine_lab_section.dart';
import 'journey_listen_lab_section.dart';
import 'journey_reminder_lab_section.dart';
import 'journey_smart_lab_section.dart';

/// Developer page of the Daily Quran Journey (QURAN_DEV_TOOLS only). Each
/// batch adds its part: J0 lock screen here, the journey engine, reading
/// estimates, listening and reminders below it.
Future<void> openQuranJourneyLab(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const QuranJourneyLabScreen()));

class QuranJourneyLabScreen extends StatelessWidget {
  const QuranJourneyLabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bn = context.isBangla;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          bn ? 'দৈনিক কুরআন জার্নি (ডেভ)' : 'Daily Quran Journey (dev)',
        ),
      ),
      body: JourneyActivityObserver(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            JourneyEngineLabSection(),
            Divider(height: 48),
            JourneySmartLabSection(),
            Divider(height: 48),
            JourneyListenLabSection(),
            Divider(height: 48),
            JourneyReminderLabSection(),
            Divider(height: 48),
            QuranLockLabSection(),
          ],
        ),
      ),
    );
  }
}

/// Reads "2:255" or "67" (a surah's first ayah); Bangla digits too.
QuranRef? quranJourneyParseRef(String text) {
  const bn = '০১২৩৪৫৬৭৮৯';
  var t = text.trim();
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(bn[i], '$i');
  }
  final m = RegExp(r'^(\d{1,3})(?::(\d{1,3}))?$').firstMatch(t);
  if (m == null) return null;
  final s = int.parse(m.group(1)!);
  final a = int.parse(m.group(2) ?? '1');
  if (s < 1 || s > 114 || a < 1) return null;
  return QuranRef(s, a);
}

/// J0: lock-screen reader, notification, full-screen check, media picture.
class QuranLockLabSection extends ConsumerStatefulWidget {
  const QuranLockLabSection({super.key, this.bridge});

  final QuranLockBridge? bridge;

  @override
  ConsumerState<QuranLockLabSection> createState() =>
      _QuranLockLabSectionState();
}

class _QuranLockLabSectionState extends ConsumerState<QuranLockLabSection> {
  late final QuranLockBridge _bridge = widget.bridge ?? QuranLockBridge();
  final _start = TextEditingController();
  final _minutes = TextEditingController(text: '3');
  QuranLockStatus? _status;
  final List<QuranLockEvent> _events = [];
  bool _fullScreen = false;
  bool _artwork = false;
  String? _message;

  // The two switches are kept on the phone (J0 test: they were lost when
  // leaving the page).
  static const _fullScreenKey = 'quran.journey.lab.full_screen';
  static const _artworkKey = 'quran.journey.lab.artwork';

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    unawaited(_loadSwitches());
  }

  Future<void> _loadSwitches() async {
    final prefs = await SharedPreferences.getInstance();
    final full = prefs.getBool(_fullScreenKey) ?? false;
    final art = prefs.getBool(_artworkKey) ?? false;
    if (!mounted) return;
    setState(() => _fullScreen = full);
    // The picture lives in the player while the app runs: set it again.
    if (art) await _setArtwork(true);
  }

  Future<void> _setFullScreen(bool on) async {
    setState(() => _fullScreen = on);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fullScreenKey, on);
  }

  @override
  void dispose() {
    _start.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final status = await _bridge.status();
    final events = await _bridge.drainEvents();
    if (!mounted) return;
    setState(() {
      _status = status;
      _events.insertAll(0, events.reversed);
    });
  }

  void _say(String text) {
    if (mounted) setState(() => _message = text);
  }

  Future<QuranLockSnapshot?> _snapshot() async {
    final bn = context.isBangla;
    final tokens = context.tokens;
    final data = await ref.read(quranDataProvider.future);
    final last = ref.read(quranLastReadProvider).value;
    final start =
        quranJourneyParseRef(_start.text) ?? last?.ref ?? const QuranRef(1, 1);
    final prefs =
        ref.read(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final app =
        ref.read(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final shown = ref.read(quranShownTranslationsProvider);
    final owner =
        await SyncMetadataDao(
          ref.read(appDatabaseProvider),
        ).getValue(SyncMetadataKeys.currentUserId) ??
        'guest';
    final minutes = int.tryParse(_minutes.text.trim()) ?? 3;
    final now = DateTime.now();
    return buildQuranLockSnapshot(
      data: data,
      start: data.clamp(start),
      translation: prefs.translationsOff || shown.isEmpty ? null : shown.first,
      fontFamily: prefs.effectiveFont.family,
      arabicSize: prefs.fontSizeOr(app),
      translationSize: prefs.translationSize ?? app.effective.banglaSize,
      palette: quranLockPaletteFrom(tokens),
      bangla: bn,
      ownerId: owner,
      targetSeconds: minutes.clamp(1, 30) * 60,
      dayKey:
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      now: now,
    );
  }

  Future<void> _send() async {
    final snap = await _snapshot();
    if (snap == null) return;
    final ok = await _bridge.setSnapshot(snap);
    _say(
      ok
          ? 'snapshot: ${snap.ayahs.length} ayahs from ${snap.ayahs.first.ref}'
          : 'snapshot refused',
    );
    await _refresh();
  }

  Future<void> _setArtwork(bool on) async {
    setState(() => _artwork = on);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_artworkKey, on);
    if (!on) {
      BackgroundQuranAudioHost.instance.artwork = null;
      return;
    }
    final snap = await _snapshot();
    if (snap == null) return;
    final byRef = {for (final a in snap.ayahs) a.ref: a};
    BackgroundQuranAudioHost.instance.artwork = QuranAyahArtwork(
      textOf: (r) {
        final a = byRef[r];
        if (a == null) return null;
        return (
          arabic: a.arabic,
          translation: a.translation,
          label: a.surahLabel,
        );
      },
      palette: snap.palette,
      fontFamily: snap.fontFamily,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final s = _status;
    Widget button(String label, Future<void> Function() onTap, {Key? key}) =>
        OutlinedButton(
          key: key,
          onPressed: () => unawaited(onTap()),
          child: Text(label),
        );
    final rows = s == null
        ? <(String, String)>[
            ('status', _bridge.available ? '…' : 'Android only'),
          ]
        : [
            ('Android SDK', '${s.sdk} · ${s.manufacturer}'),
            (
              'notifications',
              '${s.notificationsEnabled} / channel ${s.channelEnabled}',
            ),
            ('full-screen intent', '${s.canUseFullScreenIntent}'),
            (
              'keyguard',
              'secure ${s.keyguardSecure}, locked ${s.keyguardLocked}',
            ),
            (
              'lock-screen notif.',
              'show ${s.lockScreenNotifications}, private ${s.lockScreenPrivate}',
            ),
            ('exact alarms', '${s.exactAlarms}'),
            ('app engine attached', '${s.engineAttached}'),
            ('snapshot', '${s.hasSnapshot}'),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'J0 · lock screen',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(k, style: TextStyle(color: tokens.textSecondary)),
                ),
                Expanded(
                  child: Text(v, style: TextStyle(color: tokens.textPrimary)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('quran-lock-start'),
                controller: _start,
                decoration: const InputDecoration(
                  labelText: 'start (2:255; empty = last read)',
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'minutes'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            button('Send snapshot', _send, key: const Key('quran-lock-send')),
            button('Native reader', () async {
              await _bridge.openReader(QuranLockVariant.native);
            }),
            button('Flutter reader', () async {
              await _bridge.openReader(QuranLockVariant.flutter);
            }),
            button('Notification now', () async {
              final ok = await _bridge.postNotification(
                fullScreen: _fullScreen,
              );
              _say(ok ? 'posted' : 'not posted (no snapshot or no permission)');
            }),
            button('Notification in 20 s', () async {
              await _bridge.postNotification(
                delay: const Duration(seconds: 20),
                fullScreen: _fullScreen,
              );
              _say('scheduled: lock the phone now');
            }),
            button('Cancel notification', _bridge.cancelNotification),
            button('Full-screen settings', _bridge.openFullScreenSettings),
            button('Notification settings', _bridge.openNotificationSettings),
            button('Refresh / read events', _refresh),
            button('Clear', () async {
              await _bridge.clear();
              _events.clear();
              await _refresh();
            }),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Full-screen intent on the notification'),
          subtitle: const Text('Used only where Android allows it'),
          value: _fullScreen,
          onChanged: (v) => unawaited(_setFullScreen(v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ayah picture on the media card'),
          value: _artwork,
          onChanged: (v) => unawaited(_setArtwork(v)),
        ),
        if (_message != null)
          Text(_message!, style: TextStyle(color: tokens.textSecondary)),
        const SizedBox(height: 8),
        Text(
          'Events (newest first)',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (_events.isEmpty)
          Text('none', style: TextStyle(color: tokens.textSecondary)),
        for (final e in _events.take(60))
          Text(
            '${TimeOfDay.fromDateTime(e.at).format(context)}  ${e.kind.name}'
            '${e.ref == null ? '' : ' ${e.ref}'}'
            '${e.seconds == null ? '' : ' ${e.seconds}s'}'
            '${e.millis == null ? '' : ' ${e.millis}ms'}'
            '${e.variant == null ? '' : ' ${e.variant}'}'
            '${e.source == null ? '' : ' (${e.source})'}',
            style: TextStyle(color: tokens.textPrimary, fontSize: 12),
          ),
      ],
    );
  }
}
