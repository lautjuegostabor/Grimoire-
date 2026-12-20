import Foundation

enum KeyboardHeight {
    static let range = 65...115
    static let initial = 100
    static func clamp(_ n: Int) -> Int { min(range.upperBound, max(range.lowerBound, n)) }
    static let key = "keyboardHeightPercent"
    static let group = "group.ar.grimoire.grafito"
    static let shared: UserDefaults? = {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil else { return nil }
        return UserDefaults(suiteName: group)
    }()
    static var store: UserDefaults { shared ?? .standard }
    static var followsSystem: Bool {
        get { store.object(forKey: "systemKeyboardHeight") as? Bool ?? (store.object(forKey: key) == nil) }
        set { store.set(newValue, forKey: "systemKeyboardHeight") }
    }
    static var percent: Int {
        get { clamp(store.object(forKey: key) as? Int ?? initial) }
        set { store.set(clamp(newValue), forKey: key) }
    }
}
