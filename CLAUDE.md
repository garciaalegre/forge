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
  App/            ForgeApp.swift, RootView.swift (TabView), AppContainer.swift
  Core/
    Models/       todos los @Model de SwiftData (compartidos)
    Design/       Theme.swift (colores, espaciados, tipografía), componentes reutilizables
    Services/     HealthKitService, LocationTracker, FoodAnalysis/, Formatters
  Features/
    Nutrition/    pestaña Nutrición
    Gym/          pestaña Gimnasio
    Cardio/       pestaña Cardio
    Progress/     pestaña Progreso (calendario unificado)
    Settings/     objetivos, perfil, proveedor de IA
  Resources/      Assets.xcassets
```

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

## Compilar

```
xcodegen generate
xcodebuild -project Forge.xcodeproj -scheme Forge -destination 'generic/platform=iOS Simulator' -quiet build CODE_SIGNING_ALLOWED=NO
```

Un trabajo no está terminado hasta que ese build pasa con 0 errores. Corrige también los warnings que introduzcas.
