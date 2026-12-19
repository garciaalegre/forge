# Publicar una versión

Forge sigue [Semantic Versioning](https://semver.org/lang/es/): `MAYOR.MENOR.PARCHE`.

- **PARCHE** (0.2.1): solo correcciones.
- **MENOR** (0.3.0): funciones nuevas compatibles con los datos existentes.
- **MAYOR** (1.0.0): cambios que rompen compatibilidad. Mientras la app esté en `0.x`, los cambios grandes también suben la versión MENOR.

## Qué hace el workflow

Al subir un tag `vX.Y.Z`, [`release.yml`](../.github/workflows/release.yml):

1. Ejecuta los tests ([`ci.yml`](../.github/workflows/ci.yml)). Si fallan, no se publica nada.
2. Compila en Release para iPhone sin certificado.
3. Añade a la app una firma ad-hoc con sus entitlements (HealthKit). SideStore 0.6 todavía no activa HealthKit en el App ID al firmar con una cuenta gratuita y lo descarta, por eso la integración con Salud está detrás de `FeatureFlags.appleHealth`. Se mantiene el entitlement para que funcione en cuanto haya un firmador que lo conceda.
4. Empaqueta `Forge.ipa` y comprueba que su versión coincide con el tag. SideStore rechaza la instalación si no coinciden.
5. Crea el GitHub Release con el `.ipa`. Las notas salen, por orden de preferencia, de:
   - el texto del release, si ya existía;
   - la sección de esa versión en `CHANGELOG.md`;
   - el mensaje del tag;
   - "Versión X".
6. Añade la versión al principio de `apps.json` y hace commit en la rama por defecto.

## Pasos

1. Anota los cambios en `CHANGELOG.md`, en "Sin publicar". Al publicar, renombra esa sección a `## [X.Y.Z] - AAAA-MM-DD`, crea una nueva "Sin publicar" vacía encima y actualiza los enlaces del final.
2. Sube la versión en `project.yml`, en `settings.base`. Es el único sitio; la app y el widget la heredan.
   - `MARKETING_VERSION`: la versión nueva, por ejemplo `0.2.0`.
   - `CURRENT_PROJECT_VERSION`: súmale 1 en cada release.
3. Regenera el proyecto y comprueba que compila y pasan los tests:

   ```bash
   xcodegen generate
   ```

4. Commit y push:

   ```bash
   git commit -am "Release 0.2.0"
   ```

   ```bash
   git push
   ```

5. Crea el tag y súbelo:

   ```bash
   git tag -a v0.2.0 -m "Forge 0.2.0"
   ```

   ```bash
   git push origin v0.2.0
   ```

6. Cuando el workflow termine, trae el commit de `apps.json`:

   ```bash
   git pull
   ```

## Si algo falla

- **Los tests o la compilación fallan:** arregla, haz commit y mueve el tag (`git tag -f -a vX.Y.Z` y `git push -f origin vX.Y.Z`), o publica una versión PARCHE nueva.
- **Falla solo el último paso (`apps.json`):** vuelve a lanzarlo desde **Actions → Release → Run workflow** indicando el tag. Sube de nuevo el `.ipa` y no duplica la versión.
- **SideStore no ve la versión nueva:** en la app, desliza hacia abajo en Sources para recargar. Comprueba que `apps.json` tiene la versión con el tamaño y la URL correctos.

## Instalaciones de desarrollo

Ejecutar desde Xcode en tu iPhone usa la configuración Debug y tu Personal Team (equipo `B6NMY84LK4`). No pasa por SideStore ni por este proceso.
