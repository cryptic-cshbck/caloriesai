import Foundation
import SwiftUI
import SwiftData

/// Запрос на открытие листа добавления приёма пищи.
struct AddMealRequest: Identifiable {
    let id = UUID()
    let focus: AddMealFocus
    let date: Date
}

/// Запрос на редактирование существующей записи.
/// Идентификатор копируется в момент открытия, чтобы лист мог корректно
/// закрыться даже после удаления записи из базы.
struct MealEditRequest: Identifiable {
    let id: UUID
    let meal: MealEntry

    init(meal: MealEntry) {
        self.id = meal.id
        self.meal = meal
    }
}

/// Главный экран «Сегодня».
struct TodayView: View {
    @Environment(AppSettings.self) private var settings
    @State private var viewModel = TodayViewModel()
    @State private var activeSheet: ActiveSheet?

    /// Один лист на экран: настройки, добавление через ИИ или редактирование записи.
    private enum ActiveSheet: Identifiable {
        case settings
        case add(AddMealRequest)
        case edit(MealEditRequest)

        var id: String {
            switch self {
            case .settings:
                return "settings"
            case let .add(request):
                return "add-\(request.id.uuidString)"
            case let .edit(request):
                return "edit-\(request.id.uuidString)"
            }
        }
    }

    var body: some View {
        ZStack {
            AppBackground()

            DayListView(
                day: viewModel.selectedDate,
                goals: settings.goals,
                viewModel: viewModel,
                onOpenSettings: { activeSheet = .settings },
                onAddPhoto: {
                    activeSheet = .add(
                        AddMealRequest(
                            focus: .photo,
                            date: viewModel.defaultDateForNewMeal()
                        )
                    )
                },
                onAddText: {
                    activeSheet = .add(
                        AddMealRequest(
                            focus: .text,
                            date: viewModel.defaultDateForNewMeal()
                        )
                    )
                },
                onEditMeal: { meal in
                    activeSheet = .edit(MealEditRequest(meal: meal))
                }
            )
            .id(viewModel.selectedDate)
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .settings:
                SettingsView(settings: settings)
            case let .add(request):
                AddMealView(preferredFocus: request.focus, defaultDate: request.date)
            case let .edit(request):
                MealEditorView(meal: request.meal)
            }
        }
    }
}

/// Содержимое выбранного дня: кольцо калорий, карточки БЖУ и список приёмов пищи.
/// Создаётся заново для каждого дня (через .id), чтобы @Query отфильтровал записи.
struct DayListView: View {
    let day: Date
    let goals: DailyGoals
    let viewModel: TodayViewModel
    let onOpenSettings: () -> Void
    let onAddPhoto: () -> Void
    let onAddText: () -> Void
    let onEditMeal: (MealEntry) -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var meals: [MealEntry]

    init(
        day: Date,
        goals: DailyGoals,
        viewModel: TodayViewModel,
        onOpenSettings: @escaping () -> Void,
        onAddPhoto: @escaping () -> Void,
        onAddText: @escaping () -> Void,
        onEditMeal: @escaping (MealEntry) -> Void
    ) {
        self.day = day
        self.goals = goals
        self.viewModel = viewModel
        self.onOpenSettings = onOpenSettings
        self.onAddPhoto = onAddPhoto
        self.onAddText = onAddText
        self.onEditMeal = onEditMeal

        let start = RussianFormat.startOfDay(day)
        let end = RussianFormat.addDays(1, to: start)
        let predicate = #Predicate<MealEntry> { meal in
            meal.date >= start && meal.date < end
        }
        _meals = Query(
            filter: predicate,
            sort: [SortDescriptor(\MealEntry.date, order: .forward)]
        )
    }

    private var totals: DayTotals {
        DayTotals(meals: meals)
    }

    var body: some View {
        List {
            Section {
                headerRow
                    .listRowPlain(top: 6, bottom: 10)

                DateSwitcherView(viewModel: viewModel)
                    .listRowGlass(top: 0, bottom: 12, cornerRadius: 24, padding: 14, tint: Theme.accentViolet)

                CalorieRingView(totals: totals, goals: goals)
                    .listRowGlass(top: 0, bottom: 12, cornerRadius: 28, padding: 18, tint: Theme.accentPeach)

                MacroCardsView(totals: totals, goals: goals)
                    .listRowPlain(top: 0, bottom: 8)
            }

            Section {
                mealsHeader
                    .listRowPlain(top: 6, bottom: 8)

                if meals.isEmpty {
                    EmptyMealsView(isToday: RussianFormat.isSameDay(day, Date()))
                        .listRowPlain(top: 0, bottom: 24)
                } else {
                    ForEach(meals) { meal in
                        Button {
                            onEditMeal(meal)
                        } label: {
                            MealRowView(meal: meal)
                        }
                        .buttonStyle(.plain)
                        .listRowPlain(top: 0, bottom: 10)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                delete(meal)
                            } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .listSectionSpacing(0)
        .environment(\.defaultMinListRowHeight, 1)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomBar
        }
    }

    // MARK: - Заголовок

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.accentCyan)
                    Text("ИИ-Калории")
                        .font(.system(size: 23, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                }
                Text("Дневник питания")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer()

            CircleIconButton(
                systemName: "gearshape.fill",
                accessibilityLabel: "Настройки",
                size: 42
            ) {
                onOpenSettings()
            }
        }
    }

    private var mealsHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("Приёмы пищи")
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.textPrimary)

            Spacer()

            if !meals.isEmpty {
                Text("\(meals.count) · \(RussianFormat.integer(totals.calories)) ккал")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background {
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .overlay {
                                Capsule(style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                            }
                    }
                    .accessibilityLabel(Text("Записей за день: \(meals.count), всего \(totals.calories) килокалорий"))
            }
        }
    }

    // MARK: - Нижняя панель действий

    private var bottomBar: some View {
        HStack(spacing: 10) {
            Button(action: onAddPhoto) {
                HStack(spacing: 7) {
                    Image(systemName: "camera.fill")
                    Text("Сфоткать еду")
                }
            }
            .buttonStyle(
                AccentButtonStyle(
                    gradient: [Theme.accentCyan, Theme.accentViolet],
                    cornerRadius: 22,
                    height: 54
                )
            )

            Button(action: onAddText) {
                HStack(spacing: 7) {
                    Image(systemName: "text.bubble.fill")
                    Text("Описать текстом")
                }
            }
            .buttonStyle(
                AccentButtonStyle(
                    gradient: [Theme.accentViolet, Theme.accentRose],
                    cornerRadius: 22,
                    height: 54
                )
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background {
            LinearGradient(
                colors: [
                    Theme.bgTop.opacity(0.0),
                    Theme.bgTop.opacity(0.72),
                    Theme.bgTop.opacity(0.97)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        }
    }

    // MARK: - Удаление

    private func delete(_ meal: MealEntry) {
        withAnimation {
            modelContext.delete(meal)
            try? modelContext.save()
        }
    }
}
