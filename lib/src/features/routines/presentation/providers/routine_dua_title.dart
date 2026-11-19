import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../dua/utils/dua_item_title.dart';

// The routine's names for dua items; the rules live in
// `dua/utils/dua_item_title.dart` (shared with the Amal page and widgets).

/// See [titleInOtherLanguage].
bool routineTitleInOtherLanguage(String title, {required bool bangla}) =>
    titleInOtherLanguage(title, bangla: bangla);

/// The name to show for a routine [item] (see [duaAwareItemTitle]).
String routineItemTitle(
  BuildContext context,
  WidgetRef ref,
  TrackerItem item,
) => duaAwareItemTitle(context, ref, item);
