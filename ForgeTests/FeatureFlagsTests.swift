import Foundation
import Testing
@testable import Forge

struct FeatureFlagsTests {
    private func isolatedDefaults() -> UserDefaults {
        UserDefaults(suiteName: "FeatureFlagsTests-\(UUID().uuidString)") ?? .standard
    }

    @Test func foodPhotoAnalysisIsOffWithoutLaunchArgument() {
        #expect(!FeatureFlags.foodPhotoAnalysis)
    }

    @Test func appleHealthIsOffWithoutLaunchArgument() {
        #expect(!FeatureFlags.appleHealth)
    }

    @Test func disabledHealthServiceReportsUnavailable() {
        let service = HealthKitService(isEnabled: false)

        #expect(!service.isAvailable)
        #expect(!service.isWorkoutWriteAuthorized)
        #expect(!service.isWeightWriteAuthorized)
        #expect(!service.isSleepWriteAuthorized)
    }

    @Test func mockProviderOnlyExistsWhenFlagIsOn() {
        #expect(FoodAnalyzerRegistry.defaultAnalyzers(foodPhotoAnalysis: false).isEmpty)
        #expect(FoodAnalyzerRegistry.defaultAnalyzers(foodPhotoAnalysis: true).map(\.id) == ["mock"])
    }

    @Test func registryWithoutProvidersIsUnavailable() {
        let registry = FoodAnalyzerRegistry(analyzers: [], defaults: isolatedDefaults())

        #expect(!registry.isAvailable)
        #expect(registry.current.id == UnavailableFoodAnalyzer().id)
        #expect(registry.selectedID.isEmpty)
    }

    @Test func registryWithMockIsAvailable() {
        let registry = FoodAnalyzerRegistry(analyzers: [MockFoodAnalyzer()], defaults: isolatedDefaults())

        #expect(registry.isAvailable)
        #expect(registry.current.id == "mock")
    }

    @Test func unknownSavedIDFallsBackToFirstProvider() {
        let defaults = isolatedDefaults()
        defaults.set("gone", forKey: FoodAnalyzerRegistry.defaultsKey)

        let registry = FoodAnalyzerRegistry(analyzers: [MockFoodAnalyzer()], defaults: defaults)

        #expect(registry.selectedID == "mock")
    }

    @Test func unavailableAnalyzerThrowsInsteadOfCrashing() async {
        let registry = FoodAnalyzerRegistry(analyzers: [], defaults: isolatedDefaults())

        await #expect(throws: FoodAnalysisError.self) {
            _ = try await registry.current.analyze(imageData: Data(), hint: nil)
        }
    }
}
