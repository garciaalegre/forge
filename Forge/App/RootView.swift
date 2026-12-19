import SwiftData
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
    @Query private var profiles: [UserProfile]
    @Query(Self.latestMeasurement) private var measurements: [BodyMeasurement]
    @State private var selection = AppTab.initial

    var body: some View {
        if let profile = profiles.first {
            if profile.hasCompletedOnboarding || Self.skipsOnboarding {
                tabs
            } else {
                OnboardingFlowView(profile: profile, latestWeightKg: measurements.first?.weightKg)
            }
        } else {
            // El perfil se crea al arrancar (AppContainer.seedIfNeeded).
            ProgressView()
        }
    }

    /// Only the latest weight is needed to prefill the onboarding.
    private static var latestMeasurement: FetchDescriptor<BodyMeasurement> {
        var descriptor = FetchDescriptor<BodyMeasurement>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// Debug builds accept `-skipOnboarding YES` to open the tabs directly (simulator and UI tests).
    private static var skipsOnboarding: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "skipOnboarding")
        #else
        false
        #endif
    }

    private var tabs: some View {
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
