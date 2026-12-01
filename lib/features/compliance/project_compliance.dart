/// Estado de cumplimiento del proyecto móvil frente a la
/// "Guía Técnica de Arquitectura y Desarrollo Móvil (Flutter)".
///
/// El estado se calculó a partir del código y la configuración reales del
/// proyecto: no es una lista teórica. Si se agrega una función nueva, conviene
/// actualizar el ítem correspondiente.
enum ComplianceStatus {
  cumplido('Cumplido', '#22C55E'),
  parcial('Parcial', '#F59E0B'),
  pendiente('Pendiente', '#EF4444');

  const ComplianceStatus(this.label, this.color);

  final String label;
  final String color;
}

class ComplianceItem {
  const ComplianceItem({
    required this.category,
    required this.title,
    required this.status,
    required this.evidence,
  });

  final String category;
  final String title;
  final ComplianceStatus status;

  /// Evidencia concreta encontrada (o ausente) en el proyecto.
  final String evidence;
}

const complianceItems = <ComplianceItem>[
  // 1. Arquitectura MVVM
  ComplianceItem(
    category: 'Arquitectura MVVM',
    title: 'Desacople entre UI, lógica y datos',
    status: ComplianceStatus.cumplido,
    evidence:
        'ApiClient (red), AuthRepository (datos), AuthController (estado) y '
        'pantallas separadas.',
  ),
  ComplianceItem(
    category: 'Arquitectura MVVM',
    title: 'Capa View en views/',
    status: ComplianceStatus.parcial,
    evidence:
        'Las pantallas existen, pero viven en features/ y no en una carpeta '
        'views/.',
  ),
  ComplianceItem(
    category: 'Arquitectura MVVM',
    title: 'Capa ViewModel en viewmodels/',
    status: ComplianceStatus.parcial,
    evidence:
        'AuthController extiende ChangeNotifier y cumple el rol solo para '
        'autenticación; los módulos usan StatefulWidget.',
  ),
  ComplianceItem(
    category: 'Arquitectura MVVM',
    title: 'Repository y Service',
    status: ComplianceStatus.cumplido,
    evidence:
        'AuthRepository encapsula el acceso a datos y ApiClient la '
        'comunicación HTTP.',
  ),
  ComplianceItem(
    category: 'Arquitectura MVVM',
    title: 'Patrón Singleton para recursos únicos',
    status: ComplianceStatus.pendiente,
    evidence:
        'ApiClient y AuthRepository se instancian manualmente en main.dart; '
        'no hay constructor privado ni factory.',
  ),

  // 2. Estructura física del proyecto
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'main.dart con runApp y MaterialApp',
    status: ComplianceStatus.cumplido,
    evidence:
        'main.dart inicializa dependencias y PoslyApp configura '
        'MaterialApp con tema claro/oscuro.',
  ),
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'lib/ con models, services, viewmodels y views',
    status: ComplianceStatus.parcial,
    evidence:
        'Se usa core/ y features/; es funcional, pero no coincide con la '
        'estructura sugerida en la guía.',
  ),
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'test/ con pruebas unitarias y de widgets',
    status: ComplianceStatus.cumplido,
    evidence:
        'Existen 91 pruebas unitarias (API, sesión, contexto, modelos, '
        'repositorios, offline, rutas y cumplimiento) y 13 de widgets.',
  ),
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'integration_test/ para pruebas E2E',
    status: ComplianceStatus.parcial,
    evidence:
        'integration_test/app_test.dart existe y cubre el arranque en modo '
        'demo; falta ejecutarlo en un dispositivo o emulador.',
  ),
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'Versión semántica X.Y.Z+build en pubspec.yaml',
    status: ComplianceStatus.cumplido,
    evidence: 'version: 1.0.0+1.',
  ),
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'Firma de release configurada en build.gradle',
    status: ComplianceStatus.cumplido,
    evidence:
        'android/app/build.gradle.kts carga android/key.properties y usa '
        'signingConfigs.release; la keystore PKCS12 está en '
        'android/keystore/posly-release.p12.',
  ),
  ComplianceItem(
    category: 'Estructura del proyecto',
    title: 'Permisos en AndroidManifest.xml e Info.plist',
    status: ComplianceStatus.cumplido,
    evidence:
        'Android declara CAMERA y la cámara opcional; iOS incluye '
        'NSCameraUsageDescription y NSPhotoLibraryUsageDescription.',
  ),

  // 3. Flujo de trabajo
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Definición arquitectónica y control de versiones',
    status: ComplianceStatus.parcial,
    evidence:
        'Repositorio Git con la rama Natsu; no hay ramas release/* ni '
        'etiquetas vX.Y.Z.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Construcción de UI con StatelessWidget/StatefulWidget',
    status: ComplianceStatus.cumplido,
    evidence: 'Pantallas y widgets bajo MaterialApp/Scaffold con Material 3.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Consumo de APIs con http y dart:convert',
    status: ComplianceStatus.cumplido,
    evidence:
        'ApiClient usa package:http, jsonEncode/jsonDecode y Bearer token; los '
        'módulos apuntan a rutas GET verificadas del reporte v1.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Operaciones CRUD GET/POST/PUT/DELETE',
    status: ComplianceStatus.cumplido,
    evidence:
        'ApiClient implementa getJson, postJson, putJson, patchJson y '
        'deleteJson con idempotencia automática.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Manejo de códigos de estado HTTP',
    status: ComplianceStatus.cumplido,
    evidence:
        'Valida el rango 2xx y extrae message/errors de las respuestas de '
        'error.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Permisos nativos en tiempo de ejecución',
    status: ComplianceStatus.cumplido,
    evidence:
        'mobile_scanner solicita cámara al escanear e image_picker solicita '
        'acceso al capturar la evidencia de la merma.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Pruebas unitarias de modelos y lógica',
    status: ComplianceStatus.cumplido,
    evidence:
        'Modelos y repositorios de comercio, catálogo e inventario, cliente '
        'API, sesión y rutas cubiertos con pruebas unitarias.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Pruebas de widgets',
    status: ComplianceStatus.cumplido,
    evidence: 'Las 13 pruebas de widget pasan con flutter test.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Pruebas de integración E2E',
    status: ComplianceStatus.parcial,
    evidence:
        'integration_test/app_test.dart cubre el flujo de arranque en modo '
        'demo; aún no se ejecuta en un dispositivo real.',
  ),
  ComplianceItem(
    category: 'Flujo de trabajo',
    title: 'Keystore y appbundle de release ofuscado',
    status: ComplianceStatus.parcial,
    evidence:
        'Keystore de release creada y ofuscación preparada con --obfuscate y '
        '--split-debug-info; el .aab aún no se ha compilado ni probado.',
  ),

  // 4. Seguridad y datos
  ComplianceItem(
    category: 'Seguridad y datos',
    title: 'Token en almacenamiento seguro',
    status: ComplianceStatus.cumplido,
    evidence:
        'AuthRepository guarda el token con flutter_secure_storage '
        '(Keystore/Keychain).',
  ),
  ComplianceItem(
    category: 'Seguridad y datos',
    title: 'Cifrado de base de datos local y caché',
    status: ComplianceStatus.cumplido,
    evidence:
        'Hive AES-256 para cola, asignaciones, dispositivo y caché; la llave '
        'se guarda en flutter_secure_storage.',
  ),
  ComplianceItem(
    category: 'Seguridad y datos',
    title: 'HTTPS exclusivo, certificate pinning y cifrado',
    status: ComplianceStatus.parcial,
    evidence:
        'En release ApiClient rechaza HTTP (requireHttps = kReleaseMode), '
        'incluidas las subidas; no hay certificate pinning.',
  ),
  ComplianceItem(
    category: 'Seguridad y datos',
    title: 'Cierre de sesión automático ante HTTP 401',
    status: ComplianceStatus.cumplido,
    evidence:
        'ApiClient.onUnauthorized limpia la sesión y AuthController '
        'handleUnauthorized devuelve al login.',
  ),
  ComplianceItem(
    category: 'Seguridad y datos',
    title: 'Detección de root/jailbreak y ofuscación',
    status: ComplianceStatus.parcial,
    evidence:
        'flutter_jailbreak_detection está integrado con aviso visible en la '
        'app; la ofuscación está definida en el comando de release, pero el '
        'build aún no se ejecuta.',
  ),
  ComplianceItem(
    category: 'Seguridad y datos',
    title: 'Purga de logs y prints',
    status: ComplianceStatus.cumplido,
    evidence: 'No se encontraron print ni debugPrint en lib/.',
  ),

  // 5. Release
  ComplianceItem(
    category: 'Release',
    title: 'Respaldo del keystore y secretos',
    status: ComplianceStatus.pendiente,
    evidence:
        'La keystore está en android/keystore/posly-release.p12 y fuera de '
        'Git; faltan el respaldo cifrado y una contraseña definitiva (la '
        'actual es débil y quedó expuesta).',
  ),
  ComplianceItem(
    category: 'Release',
    title: 'Limpieza del entorno de desarrollo',
    status: ComplianceStatus.cumplido,
    evidence:
        'Sin contraseñas comentadas, endpoints de desarrollo ni impresiones '
        'de consola.',
  ),
  ComplianceItem(
    category: 'Release',
    title: 'Análisis estático con flutter_lints',
    status: ComplianceStatus.cumplido,
    evidence: 'flutter analyze terminó con "No issues found".',
  ),
  ComplianceItem(
    category: 'Release',
    title: 'Auditoría de dependencias de terceros',
    status: ComplianceStatus.pendiente,
    evidence: 'No se ha ejecutado Snyk ni otra auditoría de dependencias.',
  ),
  ComplianceItem(
    category: 'Release',
    title: 'Metadatos, íconos y .aab probado',
    status: ComplianceStatus.parcial,
    evidence:
        'La versión es 1.0.0+1; los íconos siguen siendo los de Flutter por '
        'defecto y no hay metadatos de Play Console ni .aab probado.',
  ),
];

/// Fecha de la última revisión contra el código y la configuración reales.
const complianceLastReviewed = '30-nov-2026';

/// Categorías en el orden en que aparecen en la guía.
List<String> get complianceCategories {
  final seen = <String>{};
  return [
    for (final item in complianceItems)
      if (seen.add(item.category)) item.category,
  ];
}

Map<ComplianceStatus, int> get complianceTotals {
  final totals = {for (final status in ComplianceStatus.values) status: 0};
  for (final item in complianceItems) {
    totals[item.status] = totals[item.status]! + 1;
  }
  return totals;
}

Map<String, Map<ComplianceStatus, int>> get complianceByCategory {
  return {
    for (final category in complianceCategories)
      category: {
        for (final status in ComplianceStatus.values)
          status: complianceItems
              .where((item) => item.category == category)
              .where((item) => item.status == status)
              .length,
      },
  };
}
