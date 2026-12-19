# Changelog

Todos los cambios relevantes de Forge se anotan aquí. El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen [Semantic Versioning](https://semver.org/lang/es/).

El workflow de publicación usa la sección de cada versión como notas del release y de SideStore. Escribe en "Sin publicar" mientras trabajas y renómbrala a la nueva versión antes de crear el tag.

## [Sin publicar]

## [0.2.1] - 2026-12-19

### Cambiado
- La integración con Apple Salud pasa a "Próximamente": SideStore no concede el permiso de HealthKit al firmar con una cuenta gratuita, así que fallaba al conectar. El resto de la app funciona igual y tus datos siguen guardándose en el iPhone.

## [0.2.0] - 2026-12-19

### Añadido
- Configuración inicial al abrir la app por primera vez: sexo, fecha de nacimiento, altura, peso, nivel de actividad y objetivo, con el cálculo de calorías y macros.
- Apartado "Próximamente" y sección "Acerca de" en Ajustes, con la política de privacidad.
- Pantalla de recuperación si la base de datos no se puede abrir, en lugar de cerrarse la app.
- Manifiesto de privacidad (`PrivacyInfo.xcprivacy`) y catálogo de textos para futuras traducciones.
- El `.ipa` para SideStore incluye el permiso de Apple Salud (entitlement de HealthKit) para que SideStore lo solicite al firmar.

### Cambiado
- El análisis de fotos de comida con IA aparece como "Próximamente" hasta que haya un proveedor real.
- Las claves de API del Llavero ya no se copian a otros dispositivos ni a las copias de seguridad.
- La versión de la app se define en un único sitio de `project.yml`.

## [0.1.0] - 2026-12-19

Primera versión.

### Añadido
- Gimnasio: rutinas, entrenos con series, descansos con aviso y Live Activity con botones para completar la serie y saltar el descanso.
- Cardio con GPS, mapa de la ruta y métricas.
- Nutrición: diario de comidas, recetas, plan de comidas semanal, lista de la compra y despensa.
- Sueño: registro de la noche, gráficas, regularidad y deuda de sueño.
- Progreso: calendario unificado, racha, peso, fuerza, cardio y logros.
- Integración con Apple Salud (lectura y escritura).
- Importación desde JSON, CSV de Hevy y CSV genérico, y copia de seguridad completa.

[Sin publicar]: https://github.com/garciaalegre/forge/compare/v0.2.1...HEAD
[0.2.1]: https://github.com/garciaalegre/forge/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/garciaalegre/forge/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/garciaalegre/forge/releases/tag/v0.1.0
