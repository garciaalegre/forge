import SwiftUI

enum AppTab: String, CaseIterable {
    case nutrition, gym, cardio, sleep, progress

    /// Debug builds accept `-startTab <name>` so a specific tab can be opened from the command line or UI tests.
    static var initial: AppTab {
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "startTab"), let tab = AppTab(rawValue: raw) {
            return tab
        }
        #endif
        return .nutrition
    }
}

struct RootView: View {
    @State private var selection = AppTab.initial

    var body: some View {
        TabView(selection: $selection) {
            Tab("Nutrición", systemImage: "fork.knife", value: AppTab.nutrition) {
                NutritionHomeView()
            }
            Tab("Gimnasio", systemImage: "dumbbell.fill", value: AppTab.gym) {
                GymHomeView()
            }
            Tab("Cardio", systemImage: "figure.run", value: AppTab.cardio) {
                CardioHomeView()
            }
            Tab("Sueño", systemImage: "moon.zzz.fill", value: AppTab.sleep) {
                SleepHomeView()
            }
            Tab("Progreso", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) {
                ProgressHomeView()
            }
        }
        .tint(Theme.accent)
    }
}

#Preview {
    RootView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
