import 'package:flutter/material.dart';

class CounterButton extends StatelessWidget {
  const CounterButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: FittedBox(child: Text(label)),
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: colorScheme.onPrimary,
        minimumSize: const Size(0, 52),
      ),
    );
  }
}
