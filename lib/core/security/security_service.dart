import 'package:flutter/foundation.dart';
import 'package:flutter_jailbreak_detection/flutter_jailbreak_detection.dart';

/// Detección de dispositivos comprometidos (root/jailbreak).
/// El fallo del plugin no bloquea la app; solo se muestra una advertencia.
abstract final class SecurityService {
  static final ValueNotifier<bool> compromised = ValueNotifier(false);

  static Future<void> check() async {
    if (kIsWeb) return;
    try {
      compromised.value = await FlutterJailbreakDetection.jailbroken;
    } catch (_) {
      compromised.value = false;
    }
  }
}
