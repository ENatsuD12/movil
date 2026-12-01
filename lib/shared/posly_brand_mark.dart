import 'package:flutter/material.dart';

import '../app/posly_theme.dart';

class PoslyBrandMark extends StatelessWidget {
  const PoslyBrandMark({
    this.compact = false,
    this.color,
    this.showName = true,
    super.key,
  });

  final bool compact;
  final Color? color;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 38.0 : 46.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(compact ? 4 : 5),
          decoration: BoxDecoration(
            color: PoslyColors.white,
            borderRadius: BorderRadius.circular(compact ? 11 : 14),
            boxShadow: [
              BoxShadow(
                color: PoslyColors.navy.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Image.asset(
            'assets/images/LOGO-CLARO.png',
            fit: BoxFit.contain,
            semanticLabel: 'Posly',
          ),
        ),
        if (showName) ...[
          const SizedBox(width: 11),
          Text(
            'PoSly',
            style: TextStyle(
              fontSize: compact ? 21 : 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: color ?? Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}
