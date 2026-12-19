# Forge — app iOS de fitness todo en uno

App personal para iPhone que une gimnasio (estilo Hevy), cardio con GPS (estilo Strava) y nutrición con análisis de fotos (estilo CalAI), más un calendario de progreso unificado. "Forge" es nombre provisional: solo aparece en `project.yml` (`name`, `CFBundleDisplayName`) y en `ForgeApp`.

## Stack (no negociable)

- Swift 6, iOS 26.0 mínimo, solo iPhone, solo vertical. SwiftUI puro (nada de UIKit salvo wrappers imprescindibles).
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`: todo es MainActor por defecto. Lo que deba salir del main actor se marca `nonisolated` o es un `actor`.
- Persistencia: SwiftData (`@Model`, `@Query`, `modelContext`). Estado: Observation (`@Observable`), nunca `ObservableObject`/`@Published`.
- Gráficas: Swift Charts. Mapas: MapKit para SwiftUI. Ubicación: CoreLocation. Salud: HealthKit. Fotos: PhotosUI.
- Sin dependencias de terceros.
- Proyecto generado con XcodeGen: **no edites `Forge.xcodeproj`**, edita `project.yml` y ejecuta `xcodegen generate`. Los archivos nuevos bajo `Forge/` se incluyen solos al regenerar.
- UI en español (literales de `Text("...")`). Código, tipos y comentarios en inglés.

## Estructura

```
project.yml
Forge/
  App/            ForgeApp.swift, AppLaunch.swift, RootView.swift (TabView), AppContainer.swift
  Core/
    Models/       todos los @Model de SwiftData (compartidos)
    Design/       Theme.swift (colores, espaciados, tipografía), componentes reutilizables (ComingSoon, Card…)
    Services/     HealthKitService, LocationTracker, FoodAnalysis/, DataTransfer/, EnergyMath, FeatureFlags, Log, Formatters
  Features/
    Onboarding/   configuración inicial (perfil y calorías)
    Nutrition/    pestaña Nutrición
    Gym/          pestaña Gimnasio
    Cardio/       pestaña Cardio
    Sleep/        pestaña Sueño
    Progress/     pestaña Progreso (calendario unificado)
    Settings/     objetivos, perfil, datos, próximamente, acerca de
  Resources/      Assets.xcassets, PrivacyInfo.xcprivacy, Localizable.xcstrings
Shared/           código compartido entre la app y ForgeWidgets (Live Activity, App Intents)
ForgeWidgets/     extensión con la Live Activity del entreno
ForgeTests/       Swift Testing
Docs/             ARCHITECTURE.md, RELEASING.md, IMPORT_FORMAT.md
```

Arquitectura: Model–View por features (ver `Docs/ARCHITECTURE.md`). Las dependencias van App → Features → Core; una feature no importa a otra. Si dos features necesitan la misma lógica, sube a `Core/`.

Reglas de propiedad: cada feature solo toca su carpeta. `Core/` es compartido: si una feature necesita cambiar un modelo o un componente de `Core/`, debe ser un cambio aditivo (propiedad nueva con valor por defecto) y hay que decirlo en el informe final.

## Convenciones

- Vistas pequeñas: un archivo por pantalla, subvistas `private struct` en el mismo archivo si son cortas. Nada de archivos de más de ~300 líneas.
- Lógica no trivial fuera de las vistas: en tipos `@Observable` (`XxxStore`/`XxxSession`) o en funciones puras testeables.
- Usa siempre el design system (`Theme`, `Card`, `StatTile`, `PrimaryButton`, etc.), nunca colores o paddings sueltos.
- Unidades: métrico. Guarda siempre en unidades base (kg, metros, segundos, kcal, gramos) como `Double`; formatea solo al mostrar, con `Core/Services/Formatters.swift`.
- Relaciones SwiftData: siempre con `@Relationship(deleteRule:inverse:)` explícito; arrays ordenados mediante una propiedad `order: Int`, nunca confiando en el orden del array.
- Todo `@Model` lleva `id: UUID` y valores por defecto en todas las propiedades (compatibilidad futura con CloudKit).
- Previews: cada pantalla con `#Preview` usando `PreviewData.container` (contenedor en memoria con datos de ejemplo).
- Accesibilidad: Dynamic Type, `accessibilityLabel` en botones de solo icono.
- No silencies errores con `try?` salvo que no haya nada útil que hacer; muestra un alert o estado de error.

## Distribución

- La app se distribuye a otras personas (SideStore), no es solo personal: nada de datos de ejemplo, atajos de prueba ni funciones a medias fuera de `#if DEBUG` o de `FeatureFlags`. Lo que no funcione de verdad se muestra como "Próximamente" (`ComingSoonView`).
- Los datos del usuario no salen del dispositivo. Secretos solo en el Llavero (`KeychainStore`), nunca en UserDefaults ni en el repositorio. Si una función nueva envía datos fuera o usa una API con "required reason", actualiza `PRIVACY.md` y `PrivacyInfo.xcprivacy`.
- No cambies el nombre ni la ruta del almacén de SwiftData, ni hagas cambios no aditivos en los modelos sin un `SchemaMigrationPlan`: los usuarios perderían sus datos.
- Versión única en `project.yml` (`settings.base.MARKETING_VERSION` y `CURRENT_PROJECT_VERSION`). Cada cambio visible para el usuario se anota en `CHANGELOG.md`, en "Sin publicar". Proceso de publicación en `Docs/RELEASING.md`.
- Licencia propietaria (`LICENSE`): no añadas código de terceros.

## Compilar

```
xcodegen generate
xcodebuild -project Forge.xcodeproj -scheme Forge -destination 'generic/platform=iOS Simulator' -quiet build CODE_SIGNING_ALLOWED=NO
```

Un trabajo no está terminado hasta que ese build pasa con 0 errores. Corrige también los warnings que introduzcas.
