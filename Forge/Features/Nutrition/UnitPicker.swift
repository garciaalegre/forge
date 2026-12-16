import SwiftUI

/// Selector de unidad: ud, g, kg, ml, l o texto libre ("Otra").
/// Se usa dentro de un `Form`. El valor se guarda en minúsculas canónicas al confirmar el formulario.
struct UnitPicker: View {
    @Binding var unit: String

    /// Modo de texto libre. Se mantiene aparte para que escribir "g" no oculte el campo.
    @State private var isCustom: Bool

    private static let customTag = "__custom__"

    init(unit: Binding<String>) {
        _unit = unit
        _isCustom = State(initialValue: !NutritionPlanningMath.unitChoices.contains(unit.wrappedValue))
    }

    private var selection: Binding<String> {
        Binding(
            get: { isCustom ? Self.customTag : unit },
            set: { newValue in
                if newValue == Self.customTag {
                    isCustom = true
                    unit = ""
                } else {
                    isCustom = false
                    unit = newValue
                }
            }
        )
    }

    var body: some View {
        Picker("Unidad", selection: selection) {
            ForEach(NutritionPlanningMath.unitChoices, id: \.self) { choice in
                Text(choice).tag(choice)
            }
            Text("Otra").tag(Self.customTag)
        }
        if isCustom {
            TextField("Unidad, p. ej. cucharada", text: $unit)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }
}
