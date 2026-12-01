import 'package:flutter/material.dart';

import '../app/posly_theme.dart';

enum PoslyTone { brand, info, success, warning, danger, neutral }

Color poslyToneColor(BuildContext context, PoslyTone tone) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (tone) {
    PoslyTone.brand => dark ? PoslyColors.turquoise : PoslyColors.navy,
    PoslyTone.info => PoslyColors.turquoise,
    PoslyTone.success => PoslyColors.successDot,
    PoslyTone.warning => PoslyColors.warningDot,
    PoslyTone.danger => PoslyColors.errorDot,
    PoslyTone.neutral =>
      dark ? PoslyColors.darkTextSecondary : PoslyColors.textMuted,
  };
}

/// Encabezado de página equivalente al `PoslyPageHeader` de la web.
class PoslyPageHeader extends StatelessWidget {
  const PoslyPageHeader({
    required this.eyebrow,
    required this.title,
    this.description,
    this.actions = const <Widget>[],
    super.key,
  });

  final String eyebrow;
  final String title;
  final String? description;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final eyebrowColor = dark ? PoslyColors.turquoise : PoslyColors.link;

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: TextStyle(
            color: eyebrowColor,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(title, style: theme.textTheme.headlineMedium),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(description!, style: theme.textTheme.bodySmall),
        ],
      ],
    );

    if (actions.isEmpty) return heading;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 620) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: heading),
              const SizedBox(width: 16),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        );
      },
    );
  }
}

/// Tarjeta base para agrupar contenido, con el mismo lenguaje que la web.
class PoslyPanel extends StatelessWidget {
  const PoslyPanel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(PoslyRadii.card),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: child,
    );
  }
}

class PoslySectionHeader extends StatelessWidget {
  const PoslySectionHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class PoslyMetricCard extends StatelessWidget {
  const PoslyMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.hint,
    this.tone = PoslyTone.brand,
    super.key,
  });

  final String label;
  final String value;
  final String? hint;
  final IconData icon;
  final PoslyTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = poslyToneColor(context, tone);

    return PoslyPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 14),
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ],
      ),
    );
  }
}

class PoslyStatusBadge extends StatelessWidget {
  const PoslyStatusBadge({
    required this.label,
    this.tone = PoslyTone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final PoslyTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = poslyToneColor(context, tone);
    final textColor = dark
        ? color
        : switch (tone) {
            PoslyTone.success => PoslyColors.successText,
            PoslyTone.warning => PoslyColors.warningText,
            PoslyTone.danger => PoslyColors.errorText,
            PoslyTone.info => PoslyColors.infoText,
            _ => color,
          };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(PoslyRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PoslyEmptyState extends StatelessWidget {
  const PoslyEmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PoslyPanel(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: PoslyColors.turquoise.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: PoslyColors.turquoise),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
          if (message != null) ...[
            const SizedBox(height: 4),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}
