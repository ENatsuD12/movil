import 'package:flutter/material.dart';

import '../commerce/commerce_models.dart';

String posDate(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day/$month/${local.year} $hour:$minute';
}

/// Los permisos vacíos significan que no se pudieron cargar; la UI deja pasar
/// y el backend sigue siendo la autoridad.
bool posCan(Set<String> permissions, String permission) =>
    permissions.isEmpty || permissions.contains(permission);

void posSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ),
  );
}

String posStatusLabel(String status) => switch (status) {
  'confirmed' => 'Confirmada',
  'cancelled' => 'Cancelada',
  'partially_refunded' => 'Devuelta parcial',
  'refunded' => 'Devuelta',
  _ => status.replaceAll('_', ' '),
};

String posAmount(double value, {bool sign = false}) {
  final prefix = sign && value > 0 ? '+' : '';
  return '$prefix${money(value)}';
}
