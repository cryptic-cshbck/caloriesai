import Foundation
import Observation

/// Общие настройки приложения: цели по КБЖУ и параметры ИИ.
/// Хранятся только локально (UserDefaults + Keychain).
@MainActor
@Observable
final class AppSettings {
    var goals: DailyGoals
    var ai: AIConfiguration

    private let goalsStore: GoalsStore
    private let settingsStore: AISettingsStore

    init(goalsStore: GoalsStore = GoalsStore(), settingsStore: AISettingsStore = AISettingsStore()) {
        self.goalsStore = goalsStore
        self.settingsStore = settingsStore
        self.goals = goalsStore.load()
        self.ai = settingsStore.load()
    }

    @discardableResult
    func updateGoals(_ newGoals: DailyGoals) -> Bool {
        let normalized = newGoals.normalized()
        guard normalized.isValid else { return false }
        goalsStore.save(normalized)
        goals = normalized
        return true
    }

    /// Сохраняет настройки ИИ. Возвращает false, если ключ не удалось записать в Keychain.
    @discardableResult
    func updateAI(_ newConfiguration: AIConfiguration) -> Bool {
        let keychainSaved = settingsStore.save(newConfiguration)
        let stored = settingsStore.load()
        ai = stored
        return keychainSaved
    }
}
