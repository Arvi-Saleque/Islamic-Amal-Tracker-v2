part of '../stats_screen.dart';

class StatsInlineLoading extends StatelessWidget {
  const StatsInlineLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Center(
        child: SizedBox(
          width: AppIconSizes.action,
          height: AppIconSizes.action,
          child: CircularProgressIndicator(
            color: tokens.reportsAccent,
            strokeWidth: 3,
          ),
        ),
      ),
    );
  }
}

class StatsInlineError extends StatelessWidget {
  const StatsInlineError({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: tokens.dangerColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
