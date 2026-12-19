import Foundation

enum Settings {
    static let refreshChoices = [1, 2, 5]
    private static let refreshKey = "refreshSeconds"

    static var refreshSeconds: Int {
        get {
            let saved = UserDefaults.standard.integer(forKey: refreshKey)
            return refreshChoices.contains(saved) ? saved : refreshChoices[0]
        }
        set { UserDefaults.standard.set(newValue, forKey: refreshKey) }
    }
}
