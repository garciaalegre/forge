<p align="center">
  <img src="source/icon.png" width="128" height="128" alt="Icono de Forge">
</p>

<h1 align="center">Forge</h1>

<p align="center">
  Gimnasio, cardio, nutrición, sueño y progreso en una sola app para iPhone.<br>
  Sin cuentas, sin anuncios y con tus datos solo en tu dispositivo.
</p>

<p align="center">
  <a href="https://github.com/garciaalegre/forge/releases/latest"><img alt="Última versión" src="https://img.shields.io/github/v/release/garciaalegre/forge?label=versi%C3%B3n"></a>
  <a href="https://github.com/garciaalegre/forge/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/garciaalegre/forge/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="iOS 26+" src="https://img.shields.io/badge/iOS-26%2B-black">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138">
</p>

---

## Funciones

- **Gimnasio:** rutinas, entrenos con series y pesos, historial y gráficas por ejercicio.
  - Descansos con aviso al terminar.
  - Live Activity en la pantalla de bloqueo para completar series y saltar descansos sin abrir la app.
- **Cardio:** grabación con GPS, también con la pantalla bloqueada, con mapa de la ruta, ritmo, récords y resumen semanal.
- **Nutrición:**
  - Diario de comidas con calorías y macros y recetas.
  - Plan de comidas semanal.
  - Lista de la compra generada desde el plan.
  - Despensa con avisos de caducidad.
- **Sueño:** registro de cada noche, calidad, regularidad y deuda de sueño.
- **Progreso:** calendario que une todo lo anterior, racha, peso, fuerza, cardio y logros.
- **Tus datos:** importa rutinas e historial desde JSON o CSV (incluido el de Hevy) y exporta una copia de seguridad completa. Formato en [Docs/IMPORT_FORMAT.md](Docs/IMPORT_FORMAT.md).

Al abrirla por primera vez, Forge te pide sexo, fecha de nacimiento, altura, peso, nivel de actividad y objetivo, y calcula tus calorías y macros.

### Próximamente

- Integración con Apple Salud: guardar entrenos, comidas, peso y sueño, e importar tu peso y tus noches. El código está hecho, pero SideStore no concede el permiso de HealthKit al firmar con una cuenta gratuita.
- Análisis de fotos de comida con IA: calorías y macros a partir de una foto.
- Sincronización con iCloud entre tus dispositivos.
- Copias de seguridad automáticas.

## Instalar

Forge se distribuye fuera de la App Store mediante [SideStore](https://sidestore.io), que firma la app con tu propio Apple ID.

1. Instala SideStore en tu iPhone siguiendo [su guía](https://docs.sidestore.io).
2. En SideStore, ve a **Sources**, pulsa **+** y pega:

   ```
   https://raw.githubusercontent.com/garciaalegre/forge/master/apps.json
   ```

3. Abre la source **Forge** e instala la app.

Con un Apple ID gratuito, las apps firmadas caducan a los 7 días. SideStore las renueva por ti. También puedes descargar el `.ipa` de [Releases](https://github.com/garciaalegre/forge/releases).

## Privacidad

Forge no tiene servidor: todo se guarda en tu iPhone y nada se envía a ningún sitio. Consulta la [política de privacidad](PRIVACY.md) y la [política de seguridad](SECURITY.md).

## Desarrollo

**Requisitos:** macOS con Xcode 26 o superior y [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). La app es solo para iPhone, en vertical, iOS 26 o superior.

```bash
xcodegen generate
```

```bash
open Forge.xcodeproj
```

El proyecto se genera desde `project.yml`: no edites `Forge.xcodeproj` a mano. Para ejecutar en tu iPhone, elige tu equipo en `DEVELOPMENT_TEAM` de `project.yml`.

Para compilar y pasar los tests desde la terminal:

```bash
xcodebuild test -project Forge.xcodeproj -scheme Forge -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO
```

### Argumentos de lanzamiento (solo Debug)

| Argumento | Efecto |
| --- | --- |
| `-seedSampleData YES` | Llena una base de datos vacía con datos de ejemplo |
| `-startTab <nutrition\|gym\|cardio\|sleep\|progress>` | Abre directamente una pestaña |
| `-skipOnboarding YES` | Salta la configuración inicial |
| `-enableUnfinishedFeatures YES` | Activa las funciones marcadas como "Próximamente" |

### Estructura

```
App/          arranque, inyección de servicios y pestañas
Core/         modelos de SwiftData, servicios y design system compartidos
Features/     una carpeta por área: Nutrition, Gym, Cardio, Sleep, Progress, Onboarding, Settings
Shared/       código común de la app y la Live Activity
ForgeWidgets/ extensión con la Live Activity del entreno
ForgeTests/   tests con Swift Testing
```

La arquitectura y sus reglas están en [Docs/ARCHITECTURE.md](Docs/ARCHITECTURE.md).

## Publicar una versión

Sube la versión en `project.yml`, anota los cambios en [CHANGELOG.md](CHANGELOG.md), y crea y sube el tag `vX.Y.Z`. El workflow ejecuta los tests, compila el `.ipa`, crea el release y actualiza la source de SideStore. Paso a paso en [Docs/RELEASING.md](Docs/RELEASING.md).

## Licencia

Copyright © 2026 Alex Garcia Alegre. Todos los derechos reservados. El código es visible pero no es de código abierto: no se puede copiar, modificar ni redistribuir sin permiso. Consulta [LICENSE](LICENSE).
