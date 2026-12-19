# Seguridad

## Versiones con soporte

Solo la última versión publicada en [Releases](https://github.com/garciaalegre/forge/releases) recibe correcciones de seguridad.

## Informar de una vulnerabilidad

No abras un issue público. Usa **Security → Report a vulnerability** en este repositorio (informe privado de GitHub). Incluye los pasos para reproducirla, la versión afectada y el impacto que crees que tiene.

Recibirás respuesta en un plazo de 7 días.

## Cómo protege Forge tus datos

- **Sin servidor ni cuentas.** La app no envía datos a ningún sitio, así que no hay datos en la nube que puedan filtrarse.
- **Base de datos local.** SwiftData se guarda en el contenedor privado de la app (Application Support), con la protección de datos de iOS: el contenido está cifrado hasta que desbloqueas el iPhone por primera vez tras encenderlo. No se usa una protección más estricta porque la grabación de cardio y los botones de la Live Activity escriben con el teléfono bloqueado.
- **Secretos en el Llavero.** Las claves de API se guardan con `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`: no se copian a otros dispositivos ni a las copias de seguridad.
- **Permisos mínimos.** Cada permiso se pide en el momento en que hace falta. El manifiesto de privacidad (`PrivacyInfo.xcprivacy`) declara que la app no rastrea ni recoge datos.
- **Sin secretos en el repositorio.** El código no contiene claves ni credenciales. El workflow de publicación solo usa el `GITHUB_TOKEN` de GitHub Actions.
- **Funciones de depuración aisladas.** Los datos de ejemplo y los atajos de prueba solo existen en compilaciones Debug.
