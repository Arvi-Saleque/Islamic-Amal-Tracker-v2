import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/presentation/prayer_times_card.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homePrayerHeroProvider);
    return _DarkPrayerCard(
      state: state,
      onRetry: () {
        final today = AppDateUtils.dateOnly(DateTime.now());
        ref.invalidate(prayerTimesProvider(today));
        ref.read(homePrayerHeroProvider.notifier).forceLocationFetch();
      },
    );
  }
}

class _DarkPrayerCard extends StatelessWidget {
  const _DarkPrayerCard({required this.state, required this.onRetry});

  final HomePrayerHeroState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final summary = state.summary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/prayer'),
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFF1A3D2B), // Deep Green
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A3D2B).withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeroMessagePanel(state: state, onRetry: onRetry),
                  ),
                  const SizedBox(width: 14),
                  _ForbiddenTimesInsidePrayerCard(state: state),
                ],
              ),
              if (summary.prayers.isNotEmpty) ...[
                const SizedBox(height: 16),
                _PrayerChipsRow(
                  prayers: summary.prayers,
                  nextPrayerName: state.nextPrayerName,
                  times: state.times,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMessagePanel extends StatelessWidget {
  const _HeroMessagePanel({required this.state, required this.onRetry});

  final HomePrayerHeroState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      HomePrayerHeroStatus.notConfigured => const _SetupPrompt(),
      HomePrayerHeroStatus.loading => const _PrayerTimesLoadingPanel(),
      HomePrayerHeroStatus.ready => _NextPrayerPanel(state: state),
      HomePrayerHeroStatus.error => _PrayerTimesErrorPanel(
          errorMessage: state.locationError,
          onRetry: onRetry,
        ),
      HomePrayerHeroStatus.noMoreToday => const _NoMorePrayersPanel(),
      HomePrayerHeroStatus.locationDisabled => _LocationDisabledPanel(onRetry: onRetry),
      HomePrayerHeroStatus.permissionDenied => _PermissionDeniedPanel(onRetry: onRetry),
      HomePrayerHeroStatus.noInternet => _NoInternetPanel(onRetry: onRetry),
    };
  }
}

class _PrayerTimesLoadingPanel extends StatelessWidget {
  const _PrayerTimesLoadingPanel();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFFF5A623),
          ),
        ),
        SizedBox(height: 12),
        Text(
          'Fetching prayer times...',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _NextPrayerPanel extends StatelessWidget {
  const _NextPrayerPanel({required this.state});

  final HomePrayerHeroState state;

  @override
  Widget build(BuildContext context) {
    final prayerName = state.nextPrayerName ?? 'Fajr';
    final scheduledTime = state.nextPrayerTime ?? DateTime.now();
    final countdownStr = _formatCountdown(scheduledTime);

    final currentPrayer = state.currentPrayerName ?? 'Isha';
    final currentRange = state.currentPrayerRange ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CURRENT PRAYER',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            letterSpacing: 0.8,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                currentPrayer,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  height: 1.1,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.stars_rounded,
              color: Color(0xFFF5A623),
              size: 16,
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (currentRange.isNotEmpty)
          Text(
            currentRange,
            style: const TextStyle(
              color: Color(0xFFE4B007),
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        const SizedBox(height: 14),
        // Countdown Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.access_time_rounded, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Next: $prayerName in',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    countdownStr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrayerTimesErrorPanel extends StatelessWidget {
  const _PrayerTimesErrorPanel({this.errorMessage, required this.onRetry});

  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          color: Colors.white60,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'Unable to load prayer times',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 4),
          Text(
            errorMessage!,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10.5,
            ),
          ),
        ],
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: onRetry,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFCFAF3),
            foregroundColor: const Color(0xFF1A3D2B),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Retry', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _NoMorePrayersPanel extends StatelessWidget {
  const _NoMorePrayersPanel();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NEXT PRAYER',
          style: TextStyle(
            color: Colors.white60,
            letterSpacing: 0.8,
            fontSize: 10,
          ),
        ),
        SizedBox(height: 8),
        Icon(
          Icons.check_circle_outline_rounded,
          color: Color(0xFFF5A623),
          size: 24,
        ),
        SizedBox(height: 8),
        Text(
          'All prayers completed today',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SetupPrompt extends StatelessWidget {
  const _SetupPrompt();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.mosque_outlined,
          color: Colors.white70,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'Prayer times not configured',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Set location to view today\'s prayer schedule',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => showPrayerTimeSettings(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFCFAF3),
            foregroundColor: const Color(0xFF1A3D2B),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Set location', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _LocationDisabledPanel extends StatelessWidget {
  const _LocationDisabledPanel({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.location_off_outlined,
          color: Colors.white70,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'Location services disabled',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Please turn on device location (GPS) and retry.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFCFAF3),
                foregroundColor: const Color(0xFF1A3D2B),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Retry GPS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => Geolocator.openLocationSettings(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white30),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Open Settings', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }
}

class _PermissionDeniedPanel extends StatelessWidget {
  const _PermissionDeniedPanel({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.no_accounts_outlined,
          color: Colors.white70,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'Location permission off',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Allow location permission to view dynamic prayer times.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: () async {
                final permission = await Geolocator.requestPermission();
                if (permission == LocationPermission.whileInUse ||
                    permission == LocationPermission.always) {
                  onRetry();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFCFAF3),
                foregroundColor: const Color(0xFF1A3D2B),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Grant', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => Geolocator.openAppSettings(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white30),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Open Settings', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoInternetPanel extends StatelessWidget {
  const _NoInternetPanel({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          color: Colors.white70,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'No internet connection',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Dynamic calculations require an active connection. Check your network.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: onRetry,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFCFAF3),
            foregroundColor: const Color(0xFF1A3D2B),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Retry Connection', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _ForbiddenTimesInsidePrayerCard extends StatelessWidget {
  const _ForbiddenTimesInsidePrayerCard({required this.state});

  final HomePrayerHeroState state;

  @override
  Widget build(BuildContext context) {
    final times = state.times;

    // Fallback if timings aren't loaded yet
    String sunriseRange = '6:02 - 6:17 AM';
    String zawalRange = '11:55 - 12:05 PM';
    String sunsetRange = '5:42 - 5:57 PM';

    if (times != null) {
      final d = times.date;

      DateTime toDateTime(TimeOfDay tod) {
        return DateTime(d.year, d.month, d.day, tod.hour, tod.minute);
      }

      final sunriseToday = toDateTime(times.sunrise);
      final sunriseForbiddenEnd = sunriseToday.add(const Duration(minutes: 15));

      final dhuhrToday = toDateTime(times.dhuhr);
      final zawalStart = dhuhrToday.subtract(const Duration(minutes: 10));

      final maghribToday = toDateTime(times.maghrib);
      final sunsetForbiddenStart = maghribToday.subtract(const Duration(minutes: 15));

      String formatRange(DateTime start, DateTime end) {
        String formatT(DateTime dt) {
          final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
          final min = dt.minute.toString().padLeft(2, '0');
          final ampm = dt.hour >= 12 ? 'PM' : 'AM';
          return '$hour:$min $ampm';
        }
        return '${formatT(start)} - ${formatT(end)}';
      }

      sunriseRange = formatRange(sunriseToday, sunriseForbiddenEnd);
      zawalRange = formatRange(zawalStart, dhuhrToday);
      sunsetRange = formatRange(sunsetForbiddenStart, maghribToday);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'FORBIDDEN TIMES',
          style: TextStyle(
            color: Color(0xFFE4B007),
            letterSpacing: 0.8,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        _ForbiddenTimeCardItem(
          icon: Icons.wb_twilight,
          label: 'Sunrise',
          time: sunriseRange,
        ),
        const SizedBox(height: 8),
        _ForbiddenTimeCardItem(
          icon: Icons.wb_sunny_outlined,
          label: 'Zawal',
          time: zawalRange,
        ),
        const SizedBox(height: 8),
        _ForbiddenTimeCardItem(
          icon: Icons.wb_twilight,
          label: 'Sunset',
          time: sunsetRange,
        ),
      ],
    );
  }
}

class _ForbiddenTimeCardItem extends StatelessWidget {
  const _ForbiddenTimeCardItem({
    required this.icon,
    required this.label,
    required this.time,
  });

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFFE4B007)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              time,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrayerChipsRow extends StatelessWidget {
  const _PrayerChipsRow({
    required this.prayers,
    this.nextPrayerName,
    this.times,
  });

  final List<HomePrayerItem> prayers;
  final String? nextPrayerName;
  final DailyPrayerTimes? times;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(color: Color(0xFF2D5C3F), height: 1),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < prayers.length; i++) ...[
              if (i > 0) const _PrayerDivider(),
              Expanded(
                child: _PrayerStatusColumn(
                  item: prayers[i],
                  isNext:
                      nextPrayerName != null &&
                      prayers[i].name.toLowerCase() ==
                          nextPrayerName!.toLowerCase(),
                  times: times,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PrayerDivider extends StatelessWidget {
  const _PrayerDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 38,
      color: const Color(0xFF2D5C3F),
    );
  }
}

class _PrayerStatusColumn extends StatelessWidget {
  const _PrayerStatusColumn({
    required this.item,
    required this.isNext,
    this.times,
  });

  final HomePrayerItem item;
  final bool isNext;
  final DailyPrayerTimes? times;

  @override
  Widget build(BuildContext context) {
    Widget statusWidget;
    if (item.status == 'prayed') {
      statusWidget = Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(
          color: Color(0xFF2D5C3F),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.check,
          color: Colors.white,
          size: 11,
        ),
      );
    } else if (isNext || item.status == 'kaza') {
      statusWidget = Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF5A623), width: 1.5),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFF5A623),
              shape: BoxShape.circle,
            ),
          ),
        ],
      );
    } else {
      statusWidget = Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.5),
        ),
      );
    }

    String timeStr = '12:00 PM';
    final localTimes = times;
    if (localTimes != null) {
      TimeOfDay? tod;
      switch (item.name.toLowerCase()) {
        case 'fajr':
          tod = localTimes.fajr;
          break;
        case 'dhuhr':
          tod = localTimes.dhuhr;
          break;
        case 'asr':
          tod = localTimes.asr;
          break;
        case 'maghrib':
          tod = localTimes.maghrib;
          break;
        case 'isha':
          tod = localTimes.isha;
          break;
      }
      if (tod != null) {
        final hour = tod.hour == 0 ? 12 : (tod.hour > 12 ? tod.hour - 12 : tod.hour);
        final min = tod.minute.toString().padLeft(2, '0');
        final ampm = tod.hour >= 12 ? 'PM' : 'AM';
        timeStr = '$hour:$min $ampm';
      }
    } else {
      timeStr = switch (item.name.toLowerCase()) {
        'fajr' => '5:02 AM',
        'dhuhr' => '12:05 PM',
        'asr' => '3:45 PM',
        'maghrib' => '6:42 PM',
        'isha' => '8:15 PM',
        _ => '12:00 PM',
      };
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        statusWidget,
        const SizedBox(height: 6),
        Text(
          item.name,
          style: TextStyle(
            color: isNext ? const Color(0xFFF5A623) : Colors.white,
            fontSize: 10.5,
            fontWeight: isNext ? FontWeight.bold : FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          timeStr,
          style: TextStyle(
            color: isNext ? const Color(0xFFF5A623) : Colors.white.withValues(alpha: 0.65),
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

String _formatCountdown(DateTime scheduledTime) {
  final remaining = scheduledTime.difference(DateTime.now());
  if (remaining.isNegative) return '00h 00m';
  final hours = remaining.inHours.toString().padLeft(2, '0');
  final minutes = (remaining.inMinutes % 60).toString().padLeft(2, '0');
  return '${hours}h ${minutes}m';
}
