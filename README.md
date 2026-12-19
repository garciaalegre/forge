# Forge

App de fitness todo en uno para iPhone: gimnasio, cardio con GPS, nutrición, sueño y un calendario de progreso unificado. Swift 6, SwiftUI y SwiftData, iOS 26 o superior.

El proyecto se genera con [XcodeGen](https://github.com/yonaskolb/XcodeGen): edita `project.yml` y ejecuta `xcodegen generate`. No edites `Forge.xcodeproj` a mano.

## Instalar con SideStore

La app se distribuye como una *source* de SideStore (formato AltStore) alojada en este repositorio. El `.ipa` va sin firmar y SideStore lo firma con tu Apple ID al instalarlo.

1. Abre SideStore en el iPhone y ve a **Sources**.
2. Pulsa **+** y pega la URL raw de `apps.json`:

   ```
   https://raw.githubusercontent.com/garciaalegre/forge/master/apps.json
   ```

3. Abre la source **Forge** e instala la app.

El repositorio tiene que ser público para que SideStore pueda leer `apps.json` y descargar el `.ipa`.

## Publicar una versión nueva

El workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) se lanza al subir un tag `v*`:

- compila en Release sin firmar y empaqueta `Forge.ipa`;
- crea el GitHub Release con el `.ipa` adjunto;
- añade la versión a `apps.json` en la rama por defecto.

Falla si la versión del `.ipa` no coincide con el tag, porque SideStore rechaza esa instalación.

1. Sube `MARKETING_VERSION` en `project.yml`, en los dos targets (`Forge` y `ForgeWidgets`). Opcionalmente sube también `CURRENT_PROJECT_VERSION`. Luego regenera el proyecto:

   ```bash
   xcodegen generate
   ```

   No cambies la versión desde la pantalla del target en Xcode: `xcodegen generate` la sobrescribiría con la de `project.yml`.

2. Haz commit y súbelo:

   ```bash
   git commit -am "Bump version to 0.2.0"
   ```

   ```bash
   git push
   ```

3. Crea el tag (sin espacios: `v` + la versión exacta) y súbelo:

   ```bash
   git tag -a v0.2.0 -m "Notas de la versión que verá SideStore"
   ```

   ```bash
   git push --tags
   ```

El mensaje del tag anotado se usa como notas de la versión en SideStore. Con un tag ligero (`git tag v0.2.0`) las notas son "Versión 0.2.0".

Para volver a publicar un tag que ya existe (por ejemplo, si el workflow falló), lánzalo a mano desde **Actions → Release → Run workflow** e indica el tag.
