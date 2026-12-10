import 'package:material_ui/material_ui.dart';

enum StatusPillTone { positive, warning, neutral }

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.icon,
    this.tone = StatusPillTone.neutral,
  });

  final String label;
  final IconData? icon;
  final StatusPillTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final Color background;
    final Color foreground;
    switch (tone) {
      case StatusPillTone.positive:
        background = colors.primaryContainer;
        foreground = colors.onPrimaryContainer;
      case StatusPillTone.warning:
        background = colors.errorContainer;
        foreground = colors.onErrorContainer;
      case StatusPillTone.neutral:
        background = colors.surfaceContainerHighest;
        foreground = colors.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
