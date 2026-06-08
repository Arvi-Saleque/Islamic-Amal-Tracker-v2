import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/partner_sharing_controller.dart';
import 'widgets/friend_sharing_card.dart';

class FriendSharingScreen extends ConsumerWidget {
  const FriendSharingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(partnerSharingControllerProvider.notifier).loadStatus();
      },
      children: const [FriendSharingCard()],
    );
  }
}
