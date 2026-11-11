/// Plantilla de ejercicio para sembrar la biblioteca en el primer arranque.
struct ExerciseTemplate {
    let name: String
    let muscle: MuscleGroup
    let equipment: Equipment
}

/// Biblioteca inicial de ejercicios habituales de gimnasio.
enum ExerciseSeed {
    static let exercises: [ExerciseTemplate] = [
        // Pecho
        ExerciseTemplate(name: "Press de banca", muscle: .chest, equipment: .barbell),
        ExerciseTemplate(name: "Press de banca inclinado", muscle: .chest, equipment: .barbell),
        ExerciseTemplate(name: "Press de banca con mancuernas", muscle: .chest, equipment: .dumbbell),
        ExerciseTemplate(name: "Press inclinado con mancuernas", muscle: .chest, equipment: .dumbbell),
        ExerciseTemplate(name: "Aperturas con mancuernas", muscle: .chest, equipment: .dumbbell),
        ExerciseTemplate(name: "Aperturas en polea", muscle: .chest, equipment: .cable),
        ExerciseTemplate(name: "Cruces en polea", muscle: .chest, equipment: .cable),
        ExerciseTemplate(name: "Press de pecho en máquina", muscle: .chest, equipment: .machine),
        ExerciseTemplate(name: "Fondos en paralelas", muscle: .chest, equipment: .bodyweight),
        ExerciseTemplate(name: "Flexiones", muscle: .chest, equipment: .bodyweight),

        // Espalda
        ExerciseTemplate(name: "Dominadas", muscle: .back, equipment: .bodyweight),
        ExerciseTemplate(name: "Jalón al pecho", muscle: .back, equipment: .cable),
        ExerciseTemplate(name: "Remo con barra", muscle: .back, equipment: .barbell),
        ExerciseTemplate(name: "Remo con mancuerna", muscle: .back, equipment: .dumbbell),
        ExerciseTemplate(name: "Remo en polea baja", muscle: .back, equipment: .cable),
        ExerciseTemplate(name: "Remo en máquina", muscle: .back, equipment: .machine),
        ExerciseTemplate(name: "Remo en T", muscle: .back, equipment: .barbell),
        ExerciseTemplate(name: "Pullover en polea", muscle: .back, equipment: .cable),
        ExerciseTemplate(name: "Hiperextensiones", muscle: .back, equipment: .bodyweight),
        ExerciseTemplate(name: "Peso muerto convencional", muscle: .back, equipment: .barbell),

        // Hombros
        ExerciseTemplate(name: "Press militar con barra", muscle: .shoulders, equipment: .barbell),
        ExerciseTemplate(name: "Press de hombro con mancuernas", muscle: .shoulders, equipment: .dumbbell),
        ExerciseTemplate(name: "Press Arnold", muscle: .shoulders, equipment: .dumbbell),
        ExerciseTemplate(name: "Elevaciones laterales", muscle: .shoulders, equipment: .dumbbell),
        ExerciseTemplate(name: "Elevaciones laterales en polea", muscle: .shoulders, equipment: .cable),
        ExerciseTemplate(name: "Pájaros con mancuernas", muscle: .shoulders, equipment: .dumbbell),
        ExerciseTemplate(name: "Press de hombro en máquina", muscle: .shoulders, equipment: .machine),
        ExerciseTemplate(name: "Face pull", muscle: .shoulders, equipment: .cable),
        ExerciseTemplate(name: "Encogimientos con barra", muscle: .shoulders, equipment: .barbell),

        // Bíceps
        ExerciseTemplate(name: "Curl con barra", muscle: .biceps, equipment: .barbell),
        ExerciseTemplate(name: "Curl con mancuernas", muscle: .biceps, equipment: .dumbbell),
        ExerciseTemplate(name: "Curl martillo", muscle: .biceps, equipment: .dumbbell),
        ExerciseTemplate(name: "Curl concentrado", muscle: .biceps, equipment: .dumbbell),
        ExerciseTemplate(name: "Curl en polea", muscle: .biceps, equipment: .cable),
        ExerciseTemplate(name: "Curl predicador en máquina", muscle: .biceps, equipment: .machine),

        // Tríceps
        ExerciseTemplate(name: "Press francés", muscle: .triceps, equipment: .barbell),
        ExerciseTemplate(name: "Press cerrado", muscle: .triceps, equipment: .barbell),
        ExerciseTemplate(name: "Extensión de tríceps en polea", muscle: .triceps, equipment: .cable),
        ExerciseTemplate(name: "Extensión de tríceps con mancuerna", muscle: .triceps, equipment: .dumbbell),
        ExerciseTemplate(name: "Patada de tríceps", muscle: .triceps, equipment: .dumbbell),
        ExerciseTemplate(name: "Fondos en banco", muscle: .triceps, equipment: .bodyweight),

        // Piernas
        ExerciseTemplate(name: "Sentadilla con barra", muscle: .legs, equipment: .barbell),
        ExerciseTemplate(name: "Sentadilla frontal", muscle: .legs, equipment: .barbell),
        ExerciseTemplate(name: "Sentadilla goblet", muscle: .legs, equipment: .kettlebell),
        ExerciseTemplate(name: "Sentadilla búlgara", muscle: .legs, equipment: .dumbbell),
        ExerciseTemplate(name: "Zancadas con mancuernas", muscle: .legs, equipment: .dumbbell),
        ExerciseTemplate(name: "Peso muerto rumano", muscle: .legs, equipment: .barbell),
        ExerciseTemplate(name: "Prensa de piernas", muscle: .legs, equipment: .machine),
        ExerciseTemplate(name: "Extensión de cuádriceps", muscle: .legs, equipment: .machine),
        ExerciseTemplate(name: "Curl femoral tumbado", muscle: .legs, equipment: .machine),
        ExerciseTemplate(name: "Curl femoral sentado", muscle: .legs, equipment: .machine),
        ExerciseTemplate(name: "Aductores en máquina", muscle: .legs, equipment: .machine),
        ExerciseTemplate(name: "Elevación de gemelos de pie", muscle: .legs, equipment: .machine),

        // Glúteos
        ExerciseTemplate(name: "Hip thrust", muscle: .glutes, equipment: .barbell),
        ExerciseTemplate(name: "Puente de glúteo", muscle: .glutes, equipment: .bodyweight),
        ExerciseTemplate(name: "Abductores en máquina", muscle: .glutes, equipment: .machine),
        ExerciseTemplate(name: "Patada de glúteo en polea", muscle: .glutes, equipment: .cable),

        // Core
        ExerciseTemplate(name: "Plancha", muscle: .core, equipment: .bodyweight),
        ExerciseTemplate(name: "Crunch abdominal", muscle: .core, equipment: .bodyweight),
        ExerciseTemplate(name: "Elevaciones de piernas colgado", muscle: .core, equipment: .bodyweight),
        ExerciseTemplate(name: "Rueda abdominal", muscle: .core, equipment: .other),
        ExerciseTemplate(name: "Giros rusos", muscle: .core, equipment: .other),
        ExerciseTemplate(name: "Crunch en polea", muscle: .core, equipment: .cable),

        // Cardio y cuerpo completo
        ExerciseTemplate(name: "Bicicleta estática", muscle: .cardio, equipment: .machine),
        ExerciseTemplate(name: "Remo en ergómetro", muscle: .cardio, equipment: .machine),
        ExerciseTemplate(name: "Saltar a la comba", muscle: .cardio, equipment: .other),
        ExerciseTemplate(name: "Peso muerto con barra hexagonal", muscle: .fullBody, equipment: .barbell),
        ExerciseTemplate(name: "Power clean", muscle: .fullBody, equipment: .barbell),
        ExerciseTemplate(name: "Swing con kettlebell", muscle: .fullBody, equipment: .kettlebell),
        ExerciseTemplate(name: "Burpees", muscle: .fullBody, equipment: .bodyweight),
        ExerciseTemplate(name: "Paseo del granjero", muscle: .fullBody, equipment: .dumbbell),
    ]
}
