import 'package:flutter/widgets.dart';

/// The largest text scale the app allows (phone size x the app's size).
const maxAppTextScale = 2.4;

/// The phone's text scaler with the app's own text size ([factor], see
/// `AppTextScale`) on top. 1 keeps the phone's scaler as it is, also its
/// non-linear scaling on Android 14+; other sizes use the phone's scale at
/// body size times [factor], at most [maxAppTextScale]. The phone's text
/// size is never switched off.
TextScaler appTextScaler(TextScaler system, double factor) {
  if (factor == 1) return system;
  const reference = 16.0;
  final systemScale = system.scale(reference) / reference;
  return TextScaler.linear(
    (systemScale * factor).clamp(0.8, maxAppTextScale).toDouble(),
  );
}

/// Puts [appTextScaler] on everything below [child].
Widget withAppTextScale(BuildContext context, Widget child, double factor) {
  if (factor == 1) return child;
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(textScaler: appTextScaler(media.textScaler, factor)),
    child: child,
  );
}
