import SwiftData
import SwiftUI

/// Hojas que se presentan desde la pantalla de Nutrición.
enum NutritionSheet: Identifiable {
    case photo(FoodPhotoSource)
    case comingSoonPhoto
    case manual
    case recipePicker
    case logRecipe(Recipe)

    var id: String {
        switch self {
        case .photo(let source): "photo-\(source)"
        case .comingSoonPhoto: "coming-soon-photo"
        case .manual: "manual"
        case .recipePicker: "recipe-picker"
        case .logRecipe(let recipe): "log-\(recipe.id.uuidString)"
        }
    }
}

struct NutritionHomeView: View {
    @Environment(AppServices.self) private var services
    @Environment(\.calendar) private var calendar
    @Query private var profiles: [UserProfile]

    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var sheet: NutritionSheet?

    private var goals: NutritionGoals {
        NutritionGoals(profile: profiles.first)
    }

    private var isToday: Bool {
        calendar.isDateInToday(selectedDay)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                dayHeader
                WeekStripView(selectedDay: $selectedDay)
                    .padding(.bottom, Theme.Spacing.s)
                DayFoodListView(day: selectedDay, goals: goals)
            }
            .navigationTitle("Nutrición")
            .navigationBarTitleDisplayMode(.large)
            .settingsToolbar()
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        KitchenHubView()
                    } label: {
                        Label("Cocina", systemImage: "refrigerator.fill")
                    }
                    .accessibilityLabel("Cocina")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        WeeklySummaryView(endingOn: selectedDay, goals: goals)
                    } label: {
                        Label("Resumen semanal", systemImage: "chart.bar.fill")
                    }
                    NavigationLink {
                        RecipeListView(mode: .browse)
                    } label: {
                        Label("Recetas", systemImage: "book.fill")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                addMenu
            }
            .sheet(item: $sheet) { sheetContent($0) }
        }
    }

    private var dayHeader: some View {
        HStack {
            Text(selectedDay.formatted(.dateTime.month(.wide).year()))
                .font(.title3.weight(.semibold))
                .contentTransition(.numericText())
            Spacer()
            if !isToday {
                Button("Volver a hoy") {
                    withAnimation(.snappy) {
                        selectedDay = calendar.startOfDay(for: .now)
                    }
                }
                .buttonStyle(.bordered)
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.top, Theme.Spacing.s)
    }

    private var addMenu: some View {
        Menu {
            if FeatureFlags.foodPhotoAnalysis {
                Button("Hacer foto", systemImage: "camera") {
                    sheet = .photo(.camera)
                }
                Button("Elegir de la galería", systemImage: "photo.on.rectangle") {
                    sheet = .photo(.gallery)
                }
            } else {
                Button("Analizar foto con IA · Próximamente", systemImage: "camera.viewfinder") {
                    sheet = .comingSoonPhoto
                }
            }
            Button("Desde receta", systemImage: "book") {
                sheet = .recipePicker
            }
            Button("Manual", systemImage: "square.and.pencil") {
                sheet = .manual
            }
        } label: {
            Label("Añadir", systemImage: "plus")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, Theme.Spacing.m)
                .background(Theme.nutrition, in: Capsule())
                .shadow(color: Theme.nutrition.opacity(0.35), radius: 12, y: 6)
        }
        .padding(.bottom, Theme.Spacing.s)
    }

    @ViewBuilder
    private func sheetContent(_ sheet: NutritionSheet) -> some View {
        switch sheet {
        case .photo(let source):
            FoodPhotoFlowView(day: selectedDay, initialSource: source)
        case .comingSoonPhoto:
            NavigationStack {
                ComingSoonView(
                    title: "Análisis de comida con IA",
                    symbol: "camera.viewfinder",
                    message: "Haz una foto de tu comida y la IA estimará el plato, sus calorías y sus macros. Tú revisas el resultado antes de guardarlo.",
                    bullets: [
                        "Haz la foto con la cámara o elígela de tu galería",
                        "La IA estima el plato, las calorías y los macronutrientes",
                        "Revisas y corriges la estimación antes de guardar",
                    ],
                    onClose: { self.sheet = nil }
                )
            }
        case .manual:
            NavigationStack {
                FoodEntryFormView(
                    editing: nil,
                    initial: FoodDraft(
                        meal: NutritionMath.defaultMeal(forHour: calendar.component(.hour, from: .now)),
                        date: NutritionMath.combine(day: selectedDay, timeOf: .now, calendar: calendar)
                    )
                )
            }
        case .recipePicker:
            NavigationStack {
                RecipeListView(mode: .pick { recipe in
                    self.sheet = .logRecipe(recipe)
                })
            }
        case .logRecipe(let recipe):
            NavigationStack {
                LogRecipeSheet(recipe: recipe, day: selectedDay)
            }
        }
    }
}

#Preview {
    NutritionHomeView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
