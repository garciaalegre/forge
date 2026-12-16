# Formato de importación y exportación de Forge

Forge puede importar datos desde un archivo JSON con formato propio ("forge"), desde los CSV de entrenos de Hevy y desde una plantilla CSV de rutinas. Todo se valida antes de escribir: primero ves una vista previa con recuentos y avisos, y solo al pulsar **Importar** se guarda.

La exportación de **Ajustes → Datos → Exportar copia de seguridad** genera un JSON "forge" completo (sin fotos) con el nombre `Forge-copia-AAAA-MM-DD.json`. Ese archivo se puede volver a importar.

## 1. Documento raíz

```json
{
  "format": "forge",
  "version": 1,
  "exercises": [],
  "routines": [],
  "workouts": [],
  "recipes": [],
  "foodEntries": [],
  "pantry": [],
  "mealPlan": [],
  "shopping": [],
  "cardio": [],
  "bodyMeasurements": [],
  "sleep": []
}
```

| Campo | Obligatorio | Descripción |
|---|---|---|
| `format` | Sí | Debe ser `"forge"`. |
| `version` | No | Debe ser `1` si está presente. |
| Listas (`exercises`, `routines`, …) | No | Todas opcionales. Incluye solo las que necesites. |

## 2. Reglas generales

- **Fechas**: ISO 8601 con hora (`2026-12-16T18:30:00`, con `Z` o `+01:00` si quieres) o solo día (`2026-12-16`). Las fechas sin zona se interpretan en la hora local del iPhone. Las fechas de comidas y pesajes se guardan a medianoche.
- **Unidades**: métrico y en unidades base. Pesos en **kg**, distancias en **metros**, duraciones en **segundos**, energía en **kcal**, nutrientes en **gramos**.
- **Ejercicios por nombre**: se buscan en la biblioteca sin distinguir mayúsculas, tildes ni espacios (`"sentadilla BULGARA"` encuentra «Sentadilla búlgara»). Si no existen, se crean como personalizados, con su músculo y equipo si los indicas, o `fullBody` y `other` si no.
- **Enums**: se aceptan el valor en inglés (`chest`) o el título en español (`Pecho`, `pecho`). Ver la sección 5.
- **Recetas en el plan y en el diario**: se enlazan por nombre exacto (sin distinguir mayúsculas ni tildes). Si la receta no existe, la comida se guarda como texto libre y verás un aviso.
- **Campos desconocidos**: se ignoran.
- **Errores**: la vista previa indica la ruta exacta del campo, por ejemplo `routines[2].exercises[0].sets: debe estar entre 1 y 50 (es 0)`.

## 3. Esquema por tipo

### 3.1 `exercises` (definiciones de ejercicios)

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `name` | texto | Sí | — | Nombre del ejercicio. |
| `muscle` | enum | No | `fullBody` | Solo se usa si el ejercicio no existe. |
| `equipment` | enum | No | `other` | Solo se usa si el ejercicio no existe. |
| `notes` | texto | No | — | |

### 3.2 `routines` (rutinas)

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `name` | texto | Sí | — | |
| `weekday` | entero | No | sin día | 1 = lunes … 7 = domingo |
| `notes` | texto | No | — | |
| `exercises` | lista | No | vacía | Ver 3.2.1 |

#### 3.2.1 `routines[].exercises[]`

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `name` | texto | Sí | — | Ejercicio por nombre. |
| `muscle` | enum | No | — | Solo si se crea el ejercicio. |
| `equipment` | enum | No | — | Solo si se crea el ejercicio. |
| `sets` | entero | No | 3 | 1 a 50 |
| `repsMin` | entero | No | 8 | 1 a 100 |
| `repsMax` | entero | No | 12 (o `repsMin` si es mayor) | 1 a 100, no menor que `repsMin` |
| `restSeconds` | número | No | 90 | 0 a 3600 |
| `notes` | texto | No | — | |

### 3.3 `workouts` (entrenos históricos)

Se importan como entrenos terminados. Todas sus series se marcan como completadas.

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `name` | texto | No | «Entreno importado» | |
| `startedAt` | fecha | Sí | — | |
| `endedAt` | fecha | Sí | — | No puede ser anterior a `startedAt`. |
| `notes` | texto | No | — | |
| `exercises` | lista | No | vacía | Ver 3.3.1 |

#### 3.3.1 `workouts[].exercises[]`

| Campo | Tipo | Obligatorio | Por defecto |
|---|---|---|---|
| `name` | texto | Sí | — |
| `notes` | texto | No | — |
| `sets` | lista | No | vacía |

#### 3.3.2 `workouts[].exercises[].sets[]`

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `weightKg` | número | No | 0 | 0 a 1000 |
| `reps` | entero | No | 0 | 0 a 1000 |
| `rpe` | número | No | — | 0 a 10 |
| `kind` | enum | No | `normal` | Ver sección 5 (`SetKind`). |

### 3.4 `recipes` (recetas)

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `name` | texto | Sí | — | |
| `summary` | texto | No | — | |
| `servings` | entero | No | 1 | 1 a 100 |
| `prepMinutes` | entero | No | 0 | 0 a 10000 |
| `kcalPerServing` | número | No | 0 | 0 a 10000 |
| `proteinPerServing` | número | No | 0 | 0 a 2000 (gramos) |
| `carbsPerServing` | número | No | 0 | 0 a 2000 (gramos) |
| `fatPerServing` | número | No | 0 | 0 a 2000 (gramos) |
| `ingredients` | lista | No | vacía | Ver 3.4.1 |
| `steps` | lista de texto | No | vacía | Pasos en orden. |
| `isFavorite` | booleano | No | `false` | |

#### 3.4.1 `recipes[].ingredients[]`

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `name` | texto | Sí | — | |
| `quantity` | texto | No | — | Cantidad tal como se muestra, p. ej. `"200 g"`. |
| `amount` | número | No | — | Cantidad numérica para sumar en la compra. |
| `unit` | texto | No | — | p. ej. `"g"`, `"ml"`, `"ud"`. |

### 3.5 `foodEntries` (comidas registradas en el diario)

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `date` | fecha | Sí | — | |
| `meal` | enum | No | `snack` | Ver `MealType`. |
| `name` | texto | Sí | — | |
| `servingDescription` | texto | No | — | p. ej. `"1 ración"`. |
| `kcal` | número | No | 0 | |
| `proteinG`, `carbsG`, `fatG` | número | No | 0 | Gramos. |
| `source` | enum | No | `manual` | `manual`, `photo`, `recipe`. |
| `notes` | texto | No | — | |
| `recipe` | texto | No | — | Nombre de la receta para enlazarla. |

### 3.6 `pantry` (despensa)

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `name` | texto | Sí | — | |
| `quantity` | número | No | 0 | |
| `unit` | texto | No | `"ud"` | `ud`, `g`, `kg`, `ml`, `l`… |
| `category` | enum | No | `other` | Ver `PantryCategory`. |
| `expiresAt` | fecha | No | — | Avisa si caduca en 3 días o menos. |
| `minimumQuantity` | número | No | — | Umbral para «se está acabando». |
| `notes` | texto | No | — | |

### 3.7 `mealPlan` (plan de comidas)

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `date` | fecha | Sí | — | Día de la comida. |
| `meal` | enum | No | `lunch` | `breakfast`, `lunch`, `dinner`, `snack`. |
| `recipe` | texto | Sí si no hay `customName` | — | Nombre de una receta (del archivo o de la app). |
| `customName` | texto | Sí si no hay `recipe` | — | Comida libre sin receta. |
| `servings` | número | No | 1 | 0.25 a 100 |
| `notes` | texto | No | — | |
| `isLogged` | booleano | No | `false` | Si ya se registró en el diario. |

Si `recipe` no existe, la entrada se guarda con ese nombre como texto libre y se muestra un aviso.

### 3.8 `shopping` (lista de la compra)

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `name` | texto | Sí | — | |
| `quantity` | número | No | 1 | |
| `unit` | texto | No | `"ud"` | |
| `category` | enum | No | `other` | Ver `PantryCategory`. |
| `isChecked` | booleano | No | `false` | Ya comprado. |
| `source` | enum | No | `manual` | `manual`, `recipe`, `mealPlan`, `pantryLow`. |
| `notes` | texto | No | — | |

### 3.9 `cardio` (actividades de cardio)

| Campo | Tipo | Obligatorio | Por defecto | Notas |
|---|---|---|---|---|
| `kind` | enum | No | `run` | `run`, `walk`, `hike`, `cycle`. |
| `name` | texto | No | Nombre del tipo | |
| `startedAt` | fecha | Sí | — | |
| `durationSeconds` | número | No | 0 | Segundos. |
| `distanceMeters` | número | No | 0 | Metros. |
| `elevationGainMeters` | número | No | 0 | Metros de desnivel positivo. |
| `kcal` | número | No | 0 | |
| `avgHeartRate` | número | No | — | 30 a 250 ppm. |
| `notes` | texto | No | — | |
| `route` | lista | No | sin ruta | Puntos GPS en orden. |

#### 3.9.1 `cardio[].route[]`

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `lat` | número | Sí | — | -90 a 90 |
| `lon` | número | Sí | — | -180 a 180 |
| `alt` | número | No | 0 | Metros sobre el nivel del mar. |
| `t` | fecha | Sí | — | Momento del punto. |

### 3.10 `bodyMeasurements` (pesajes)

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `date` | fecha | Sí | — | |
| `weightKg` | número | Sí | — | 1 a 500 |
| `bodyFatPercent` | número | No | — | 1 a 70 |
| `notes` | texto | No | — | |

### 3.11 `sleep` (noches de sueño)

| Campo | Tipo | Obligatorio | Por defecto | Validación |
|---|---|---|---|---|
| `bedtime` | fecha | Sí | — | Hora en que te acostaste. |
| `wakeTime` | fecha | Sí | — | Debe ser posterior a `bedtime`. |
| `quality` | entero | No | 0 | 0 (sin valorar) a 5 |
| `awakenings` | entero | No | 0 | 0 a 50 |
| `notes` | texto | No | — | |
| `source` | enum | No | `manual` | `manual` o `health`. |
| `healthSampleID` | texto | No | — | Identificador de Salud; normalmente no lo necesitas. |

La noche se asigna al día en que te despiertas (`wakeTime`).

## 4. Ejemplos completos

### 4.1 Rutina de 4 días

Equivalente a `Docs/examples/rutina-ejemplo.json`. Se importa sin avisos con la biblioteca incluida.

```json
{
  "format": "forge",
  "version": 1,
  "routines": [
    {
      "name": "Empuje",
      "weekday": 1,
      "notes": "Pecho, hombros y tríceps",
      "exercises": [
        { "name": "Press de banca", "sets": 4, "repsMin": 6, "repsMax": 8, "restSeconds": 120 },
        { "name": "Press militar con barra", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 90 },
        { "name": "Elevaciones laterales", "sets": 3, "repsMin": 12, "repsMax": 15, "restSeconds": 60 },
        { "name": "Extensión de tríceps en polea", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 60 }
      ]
    },
    {
      "name": "Tirón",
      "weekday": 2,
      "notes": "Espalda y bíceps",
      "exercises": [
        { "name": "Dominadas", "sets": 4, "repsMin": 6, "repsMax": 10, "restSeconds": 120 },
        { "name": "Remo con barra", "sets": 4, "repsMin": 8, "repsMax": 10, "restSeconds": 90 },
        { "name": "Jalón al pecho", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 75 },
        { "name": "Curl con barra", "sets": 3, "repsMin": 8, "repsMax": 12, "restSeconds": 60 }
      ]
    },
    {
      "name": "Piernas",
      "weekday": 4,
      "notes": "Cuádriceps, isquios y glúteos",
      "exercises": [
        { "name": "Sentadilla con barra", "sets": 4, "repsMin": 6, "repsMax": 8, "restSeconds": 150 },
        { "name": "Peso muerto rumano", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 120 },
        { "name": "Prensa de piernas", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 90 },
        { "name": "Curl femoral tumbado", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 60 }
      ]
    },
    {
      "name": "Brazos y hombros",
      "weekday": 5,
      "notes": "Trabajo de accesorios",
      "exercises": [
        { "name": "Curl martillo", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 60 },
        { "name": "Press francés", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 75 },
        { "name": "Elevaciones laterales", "sets": 3, "repsMin": 12, "repsMax": 15, "restSeconds": 45 },
        { "name": "Plancha", "sets": 3, "repsMin": 30, "repsMax": 60, "restSeconds": 60 }
      ]
    }
  ]
}
```

### 4.2 Recetas, plan semanal, despensa, compra y sueño

```json
{
  "format": "forge",
  "version": 1,
  "recipes": [
    {
      "name": "Bowl de pollo y quinoa",
      "summary": "Bowl alto en proteína para la semana.",
      "servings": 2,
      "prepMinutes": 25,
      "kcalPerServing": 480,
      "proteinPerServing": 38,
      "carbsPerServing": 50,
      "fatPerServing": 12,
      "ingredients": [
        { "name": "Pechuga de pollo", "quantity": "300 g", "amount": 300, "unit": "g" },
        { "name": "Quinoa cocida", "quantity": "160 g", "amount": 160, "unit": "g" },
        { "name": "Pepino", "quantity": "1 unidad", "amount": 1, "unit": "ud" },
        { "name": "Aguacate", "quantity": "1/2 unidad", "amount": 0.5, "unit": "ud" }
      ],
      "steps": ["Cuece la quinoa.", "Saltea el pollo con especias.", "Monta el bowl con verduras."],
      "isFavorite": true
    },
    {
      "name": "Revuelto de espinacas",
      "summary": "Cena ligera de diez minutos.",
      "servings": 1,
      "prepMinutes": 10,
      "kcalPerServing": 320,
      "proteinPerServing": 24,
      "carbsPerServing": 6,
      "fatPerServing": 22,
      "ingredients": [
        { "name": "Huevos", "quantity": "3 unidades", "amount": 3, "unit": "ud" },
        { "name": "Espinacas frescas", "quantity": "100 g", "amount": 100, "unit": "g" },
        { "name": "Queso fresco", "quantity": "30 g", "amount": 30, "unit": "g" }
      ],
      "steps": ["Saltea las espinacas.", "Añade los huevos batidos y remueve a fuego suave."]
    }
  ],
  "mealPlan": [
    { "date": "2026-12-21", "meal": "breakfast", "customName": "Overnight oats", "servings": 1 },
    { "date": "2026-12-21", "meal": "lunch", "recipe": "Bowl de pollo y quinoa", "servings": 2 },
    { "date": "2026-12-21", "meal": "dinner", "customName": "Tortilla francesa" },
    { "date": "2026-12-22", "meal": "breakfast", "customName": "Tostadas con aguacate" },
    { "date": "2026-12-22", "meal": "lunch", "recipe": "Bowl de pollo y quinoa", "servings": 2 },
    { "date": "2026-12-22", "meal": "dinner", "recipe": "Revuelto de espinacas" },
    { "date": "2026-12-23", "meal": "breakfast", "customName": "Overnight oats", "servings": 1 },
    { "date": "2026-12-23", "meal": "lunch", "customName": "Ensalada de garbanzos" },
    { "date": "2026-12-23", "meal": "dinner", "recipe": "Revuelto de espinacas" },
    { "date": "2026-12-24", "meal": "breakfast", "customName": "Tostadas con aguacate" },
    { "date": "2026-12-24", "meal": "lunch", "recipe": "Bowl de pollo y quinoa", "servings": 2 },
    { "date": "2026-12-24", "meal": "dinner", "customName": "Salmón con verduras" },
    { "date": "2026-12-25", "meal": "lunch", "customName": "Cena especial", "servings": 2, "notes": "Comida de Navidad" },
    { "date": "2026-12-26", "meal": "lunch", "customName": "Sobras de la cena", "servings": 1 }
  ],
  "pantry": [
    { "name": "Huevos", "quantity": 6, "unit": "ud", "category": "dairy", "expiresAt": "2026-12-20", "minimumQuantity": 3 },
    { "name": "Arroz integral", "quantity": 500, "unit": "g", "category": "pantry" },
    { "name": "Quinoa", "quantity": 300, "unit": "g", "category": "pantry", "minimumQuantity": 100 }
  ],
  "shopping": [
    { "name": "Pechuga de pollo", "quantity": 500, "unit": "g", "category": "meatFish", "source": "mealPlan" },
    { "name": "Pepino", "quantity": 2, "unit": "ud", "category": "produce" },
    { "name": "Leche semidesnatada", "quantity": 1, "unit": "l", "category": "dairy", "source": "pantryLow" }
  ],
  "sleep": [
    { "bedtime": "2026-12-13T23:30:00", "wakeTime": "2026-12-14T07:15:00", "quality": 4, "awakenings": 0 },
    { "bedtime": "2026-12-14T23:50:00", "wakeTime": "2026-12-15T07:00:00", "quality": 3, "awakenings": 2, "notes": "Cena tardía" },
    { "bedtime": "2026-12-15T23:10:00", "wakeTime": "2026-12-16T06:50:00", "quality": 5, "awakenings": 0 }
  ]
}
```

Una noche se asigna al día en que te despiertas: la del 15 al 16 cuenta para el día 16.

## 5. Valores de los enums

Se aceptan los valores en inglés o su título en español (sin tildes, mayúsculas ni espacios).

| Enum | Valores (rawValue → título) |
|---|---|
| `muscle` (MuscleGroup) | `chest` → Pecho, `back` → Espalda, `shoulders` → Hombros, `biceps` → Bíceps, `triceps` → Tríceps, `legs` → Piernas, `glutes` → Glúteos, `core` → Core, `cardio` → Cardio, `fullBody` → Cuerpo completo |
| `equipment` (Equipment) | `barbell` → Barra, `dumbbell` → Mancuerna, `machine` → Máquina, `cable` → Polea, `bodyweight` → Peso corporal, `kettlebell` → Kettlebell, `band` → Banda, `other` → Otro |
| `kind` de series (SetKind) | `warmup` → Calentamiento, `normal` → Normal, `drop` → Drop set (`dropset` en Hevy), `failure` → Al fallo |
| `meal` (MealType) | `breakfast` → Desayuno, `lunch` → Comida, `dinner` → Cena, `snack` → Snack |
| `source` de comidas (FoodSource) | `manual` → Manual, `photo` → Foto, `recipe` → Receta |
| `category` (PantryCategory) | `produce` → Frutas y verduras, `meatFish` → Carne y pescado, `dairy` → Lácteos y huevos, `bakery` → Pan y cereales, `pantry` → Despensa seca, `canned` → Conservas, `frozen` → Congelados, `spices` → Especias y salsas, `drinks` → Bebidas, `snacks` → Snacks, `other` → Otros |
| `source` de compra (ShoppingSource) | `manual` → Manual, `recipe` → Receta, `mealPlan` → Plan de comidas, `pantryLow` → Despensa baja |
| `kind` de cardio (CardioKind) | `run` → Carrera, `walk` → Caminata, `hike` → Senderismo, `cycle` → Ciclismo |
| `source` de sueño (SleepSource) | `manual` → Manual, `health` → Salud |

## 6. CSV de entrenos de Hevy (`workouts.csv`)

Se detecta por la cabecera (`title`, `start_time`, `exercise_title`). Se mapean las columnas **por nombre**, así que el orden no importa y las columnas que sobren se ignoran. Admite comillas y comas dentro de comillas (`""` para una comilla literal).

Cabecera usada:

```
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
```

- Cada fila es una serie. Las filas con el mismo `title` y `start_time` forman un entreno; dentro, se agrupan por `exercise_title`.
- Fechas: `11 Dec 2024, 18:02` (formato de Hevy). También se aceptan ISO 8601.
- `set_type`: `normal`, `warmup`, `failure`, `dropset`.
- `weight_kg` vacío cuenta como 0. `reps` vacío cuenta como 0.
- `exercise_notes` se guarda como nota del ejercicio en ese entreno; `description` como nota del entreno.
- Las columnas `superset_id`, `distance_km` y `duration_seconds` se ignoran.

Ejemplo:

```
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
"Empuje, día 1","11 Dec 2024, 18:02","11 Dec 2024, 18:58","Buen ""entreno"", con energía",Press de banca,,"Agarre medio, pausa",0,warmup,60,10,,,
"Empuje, día 1","11 Dec 2024, 18:02","11 Dec 2024, 18:58","Buen ""entreno"", con energía",Press de banca,,"Agarre medio, pausa",1,normal,80,8,,,8.5
```

## 7. CSV genérico de rutinas

Se detecta por las columnas `routine` y `exercise`. Cada fila es un ejercicio de la rutina; las filas con el mismo `routine` forman una rutina.

Cabecera:

```
routine,weekday,exercise,sets,reps_min,reps_max,rest_seconds,notes
```

| Columna | Descripción |
|---|---|
| `routine` | Nombre de la rutina. Obligatorio. |
| `weekday` | 1 a 7 (1 = lunes) o el nombre del día (`lunes`, `martes`…, `monday`…). Se toma de la primera fila de cada rutina. |
| `exercise` | Nombre del ejercicio. Obligatorio. |
| `sets`, `reps_min`, `reps_max`, `rest_seconds` | Números. Vacío = valor por defecto de la sección 3.2.1. |
| `notes` | Nota del ejercicio. |

Ejemplo:

```
routine,weekday,exercise,sets,reps_min,reps_max,rest_seconds,notes
Empuje,lunes,Press de banca,4,6,8,120,"Bajar despacio, 2 s"
Empuje,lunes,Press militar con barra,3,8,10,90,
Tirón,5,Dominadas,4,6,10,120,
```

## 8. Importar y exportar en la app

- **Importar**: Ajustes → Datos → Importar datos. Elige un archivo (JSON o CSV) o pulsa «Pegar desde el portapapeles».
- **Vista previa**: recuentos por tipo, avisos (ejercicios que se crearán, recetas desconocidas en el plan) y errores (con la ruta del campo). Con errores no se puede importar.
- **Ya existe**: si una rutina o receta tiene el mismo nombre que una existente, eliges **Reemplazar** (por defecto: borra la anterior y guarda la nueva) u **Omitir** (conserva la actual). Los demás tipos siempre se añaden.
- **Crear con IA**: «Copiar instrucciones para la IA» copia un prompt con este formato. Pégalo en ChatGPT o Claude junto con lo que quieres (p. ej. «Créame una rutina de 4 días para ganar masa») y pega la respuesta en la app.
- **Copia de seguridad**: Ajustes → Datos → Exportar copia de seguridad. Incluye todo salvo fotos. Los ejercicios de la biblioteca incluida no se exportan: se resuelven por nombre al importar.
