import Foundation

enum KeyboardHeight {
    static let key = "keyboardHeightPercent"
    static let group = "group.ar.grimoire.grafito"
    static let shared: UserDefaults? = {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil else { return nil }
        return UserDefaults(suiteName: group)
    }()
    static var store: UserDefaults { shared ?? .standard }
    static var percent: Int {
        get { min(120, max(80, store.object(forKey: key) as? Int ?? 100)) }
        set { store.set(min(120, max(80, newValue)), forKey: key) }
    }
}
