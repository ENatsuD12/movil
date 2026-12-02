# Respaldo cifrado de la keystore

La keystore de release es el activo más crítico de la app: **sin ella no se
pueden publicar actualizaciones** en Google Play. Debe existir al menos una
copia cifrada fuera del equipo y del repositorio.

## Contenido del respaldo

- `posly-release.p12` (o el archivo configurado en `storeFile`).
- `key.properties` con alias y contraseñas.
- `README.txt` con instrucciones de restauración.

Todo se empaqueta en un `tar.gz` y se cifra con **GPG AES-256**.

## Crear el respaldo

Desde `D:\PosLyEnd\movil`:

```powershell
.\scripts\backup-keystore.ps1
```

Por defecto se guarda en:

```text
D:\PosLyEnd\keystore-backups\posly-keystore-<fecha>.tar.gz.gpg
```

GPG pedirá una contraseña. Usa una **distinta a la de la keystore**, lo
suficientemente larga, y guárdala en un gestor de contraseñas o en un lugar
seguro fuera del equipo.

Comprobar requisitos sin cifrar:

```powershell
.\scripts\backup-keystore.ps1 -DryRun
```

## Restaurar

```powershell
.\scripts\restore-keystore.ps1 -Backup "D:\ruta\posly-keystore-2026....tar.gz.gpg"
```

Restaura en `android/key.properties` y `android/keystore/`. Revisa que
`storeFile` apunte a `../keystore/<archivo>`.

## Reglas

- **Nunca** subas el respaldo, la keystore ni `key.properties` al repositorio.
- Guarda el respaldo en al menos dos ubicaciones: disco externo cifrado y
  almacenamiento en la nube con cifrado.
- No compartas la contraseña de GPG por el mismo canal que el respaldo.
- Si pierdes la keystore, no podrás actualizar la app publicada; tendrías que
  publicar con otro `applicationId`.

## Sobre la contraseña actual

La autoevaluación del proyecto indica que la contraseña de la keystore actual
es débil y quedó expuesta. Como se decidió mantener la keystore:

- **Si aún no has publicado** en Play Console, rota la keystore y su contraseña
  antes del primer envío.
- **Si ya publicaste**, no cambies la keystore: romperías las actualizaciones.
  Cambia la contraseña solo si puedes re-firmar con la misma llave y respalda
  inmediatamente.
- Crea el respaldo cifrado antes de cualquier rotación.

## Herramienta

El script usa GPG. En Windows suele venir con Git for Windows:

```text
C:\Program Files\Git\usr\bin\gpg.exe
```

Si no está, instala GnuPG y vuelve a ejecutar el script.
