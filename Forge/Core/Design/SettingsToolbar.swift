import SwiftUI

extension View {
    /// Adds the gear button that presents `SettingsView` as a sheet. Apply to each tab's root view.
    func settingsToolbar() -> some View {
        modifier(SettingsToolbarModifier())
    }
}

private struct SettingsToolbarModifier: ViewModifier {
    @State private var isPresented = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Ajustes", systemImage: "gearshape") {
                        isPresented = true
                    }
                }
            }
            .sheet(isPresented: $isPresented) {
                SettingsView()
            }
    }
}
