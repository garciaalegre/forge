# Arquitectura

Forge es una app nativa de iPhone en SwiftUI. Usa la arquitectura que Apple propone para SwiftUI con SwiftData y Observation: **Model–View por features**. Los modelos de SwiftData son la fuente de verdad, las vistas los leen directamente y la lógica vive en stores `@Observable` y en funciones puras.

## Por qué no MVC ni MVVM

- **MVC** es el patrón de UIKit: el controlador existe para sincronizar a mano vistas imperativas con el modelo. En SwiftUI la vista ya es una función del estado, así que ese papel desaparece.
- **MVVM con un ViewModel por pantalla** duplica en SwiftUI lo que ya dan `@Query` y `@Observable`: copiar los modelos al ViewModel rompe la observación de SwiftData y añade código de sincronización.
- Por eso Forge no pone un ViewModel en cada pantalla. Lo crea solo cuando hay estado o lógica que merece vivir fuera de la vista: es el `XxxStore` o `XxxSession`, que cumple ese papel solo donde aporta.

## Capas

```
┌──────────────────────────────────────────────────────────┐
│ App          ForgeApp · AppLaunch · RootView              │  arranque, inyección, pestañas
├──────────────────────────────────────────────────────────┤
│ Features     Nutrition · Gym · Cardio · Sleep · Progress │  pantallas + stores + lógica pura
│              Onboarding · Settings                        │
├──────────────────────────────────────────────────────────┤
│ Core         Models · Services · Design                   │  compartido por todas las features
├──────────────────────────────────────────────────────────┤
│ Shared       código común de la app y la extensión        │  Live Activity, App Intents
└──────────────────────────────────────────────────────────┘
```

Las dependencias solo van hacia abajo. Una feature puede usar `Core`, pero no otra feature ni `App`. `Core` no conoce ninguna feature. Si dos features necesitan la misma lógica, esa lógica sube a `Core`; así se hizo con `EnergyMath`, que usan Onboarding y Ajustes.

## Piezas de cada feature

| Pieza | Qué es | Ejemplos |
| --- | --- | --- |
| Vista | `struct` de SwiftUI, una pantalla por archivo y subvistas `private` | `SleepHomeView`, `ActiveWorkoutView` |
| Store / Session | `@Observable` con el estado y las acciones de un flujo | `OnboardingStore`, `CardioRecordingSession`, `WorkoutLiveController` |
| Lógica pura | `enum` con funciones estáticas, sin SwiftUI ni SwiftData, cubierta por tests | `GymMath`, `SleepMath`, `NutritionPlanningMath` |
| Persistencia | Funciones que leen y escriben en un `ModelContext` | `CardioPersistence`, `SleepPersistence`, `MealPlanActions` |

Una vista lee con `@Query`, delega las acciones en un store o en funciones de persistencia y muestra los errores con `errorAlert`. Nunca los silencia.

## Datos

- **SwiftData** guarda todo el contenido del usuario. Los modelos están en `Core/Models` y se registran en `ForgeSchema`.
  - Reglas para poder migrar sin perder datos (y para una futura sincronización con CloudKit): todo `@Model` tiene `id: UUID` y valores por defecto, las relaciones declaran `deleteRule` e `inverse`, y el orden se guarda en una propiedad `order`.
  - Los cambios en modelos deben ser **aditivos** (propiedad nueva con valor por defecto). Renombrar o borrar una propiedad exige un `SchemaMigrationPlan`.
- **Ubicación del almacén:** `Application Support/default.store`, con la protección de datos por defecto de iOS. El nombre y la ruta no se cambian: los usuarios perderían sus datos.
- **Imágenes y rutas GPS** se guardan con `@Attribute(.externalStorage)`, fuera de la base de datos pero dentro del contenedor de la app.
- **UserDefaults** guarda solo preferencias (proveedor elegido, flags de depuración). Nunca datos personales.
- **Llavero** (`KeychainStore`) para cualquier secreto, solo en este dispositivo.
- **Apple Salud** es una fuente externa: Forge lee y escribe a través de `HealthKitService`, que es la única pieza que conoce HealthKit.

## Servicios y arranque

- `AppLaunch` crea el `ModelContainer` y los `AppServices`. Si la base de datos no abre, muestra `StartupFailureView` con la opción de reintentar, en lugar de cerrar la app.
- `AppServices` agrupa los servicios compartidos (`HealthKitService`, `NotificationService`, `WorkoutLiveController`, `FoodAnalyzerRegistry`) y se inyecta con `.environment`.
- Al terminar de arrancar se siembra el perfil y la biblioteca de ejercicios (`AppContainer.seedIfNeeded`). `RootView` muestra el onboarding si el perfil no lo ha completado.

## Concurrencia

- Todo el target compila con `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`: las vistas, los stores y SwiftData viven en el main actor.
- El trabajo pesado (procesar imágenes, parsear CSV, consultas a HealthKit) se marca `nonisolated` o va en un `actor`.
- Los App Intents de la Live Activity se ejecutan en el proceso de la app y esperan a que la actividad se actualice antes de devolver, porque iOS suspende la app justo después.

## Extensión de widgets

`ForgeWidgets` contiene la Live Activity del entreno. Comparte con la app el código de `Shared/`: atributos de la actividad e intents. La app es la dueña de los datos; la extensión solo pinta el estado que recibe.

## Funciones sin terminar

`FeatureFlags` decide qué funciones están disponibles. Una función a medias se muestra como "Próximamente" con `ComingSoonView` y su código queda detrás del flag. En Debug se pueden activar con el argumento de lanzamiento `-enableUnfinishedFeatures YES`.

## Tests

`ForgeTests` usa Swift Testing y cubre la lógica pura y los stores con un contenedor en memoria (`AppContainer.makeModelContainer(inMemory: true)`). Cada lógica nueva no trivial lleva sus tests. El workflow de CI los ejecuta en cada push y antes de cada release.

## Proyecto

El `.xcodeproj` se genera con XcodeGen a partir de `project.yml`. No se edita a mano. Los archivos nuevos dentro de `Forge/` se incluyen solos al ejecutar `xcodegen generate`.
