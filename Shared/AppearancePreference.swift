import Foundation
import UserNotifications
import WidgetKit

// Independent axes. Keep the original wire format for all six legacy presets.
// The Negro treatment is the already-approved rollback, not a new recolor.
struct AppearanceMode: Hashable {
    enum Family: String, CaseIterable, Hashable {
        case plumpy, favorites, syeV1
        var title: String {
            switch self {
            case .plumpy: return "Plumpy"
            case .favorites: return "Favorites"
            case .syeV1: return "Sye v1"
            }
        }
    }
    enum Treatment: String, CaseIterable, Hashable {
        case pastel, black, muted
        var title: String {
            switch self {
            case .pastel: return "Pastel"
            case .black: return "Negro original"
            case .muted: return "Nocturna"
            }
        }
    }
    enum WiFiColor: String, CaseIterable, Hashable {
        case black, blue, green
        var title: String {
            switch self {
            case .black: return "Negro"
            case .blue: return "Celeste"
            case .green: return "Verde"
            }
        }
    }
    enum IconSize: String, CaseIterable, Hashable {
        case normal, large
        var title: String { self == .normal ? "Normal" : "Grande" }
    }
    var family: Family = .plumpy
    var treatment: Treatment = .pastel
    var wifiColor: WiFiColor = .black
    var iconSize: IconSize = .normal

    static let pastel = Self()
    static let pastelXL = Self(wifiColor: .blue, iconSize: .large)
    static let black = Self(treatment: .black)
    static let coloridoSmall = Self(wifiColor: .blue)
    static let coloridoSmallGreen = Self(wifiColor: .green)
    static let favoritesGreen = Self(family: .favorites, wifiColor: .green)
    static let legacy: [(String, Self)] = [
        ("pastel", .pastel), ("pastelXL", .pastelXL), ("black", .black),
        ("coloridoSmall", .coloridoSmall), ("coloridoSmallGreen", .coloridoSmallGreen),
        ("favoritesGreen", .favoritesGreen)
    ]

    var rawValue: String {
        if let match = Self.legacy.first(where: { $0.1 == self }) { return match.0 }
        return ["v2", family.rawValue, treatment.rawValue, wifiColor.rawValue, iconSize.rawValue].joined(separator: "|")
    }
    static func restored(_ raw: String) -> Self? {
        if raw == "favoritesBlue" { return .favoritesGreen }
        if let match = legacy.first(where: { $0.0 == raw }) { return match.1 }
        let parts = raw.split(separator: "|").map(String.init)
        guard parts.count == 5, parts[0] == "v2",
              let family = Family(rawValue: parts[1]),
              let treatment = Treatment(rawValue: parts[2]),
              let wifiColor = WiFiColor(rawValue: parts[3]),
              let iconSize = IconSize(rawValue: parts[4]) else { return nil }
        return Self(family: family, treatment: treatment, wifiColor: wifiColor, iconSize: iconSize)
    }

    var isFavorites: Bool { family == .favorites }
    var isSye: Bool { family == .syeV1 }
    var usesOriginalBlack: Bool { treatment == .black }
    var usesMutedPalette: Bool { treatment == .muted }
    var usesBlueWiFi: Bool { wifiColor == .blue }
    var usesGreenWiFi: Bool { wifiColor == .green }
    var isLarge: Bool { iconSize == .large }

    private static let favoritesOverrides: Set<String> = [
        "cc_rotacion_on", "cc_rotacion_off", "cc_vpn_off", "cc_lector_qr_button",
        "cc_punto_blanco_on", "cc_punto_blanco_off", "cc_chatgpt_button",
        "cc_avion_on", "cc_avion_off", "cc_ahorro_charging", "cc_ahorro_off",
        "cc_ahorro_on", "cc_hotspot_on", "cc_hotspot_off", "cc_datos_on",
        "cc_datos_off", "cc_airdrop_off", "cc_airdrop_on"
    ]
    // The approved Sye v1 family is independent of the legacy symbol families.
    // Special character/refresh controls and Glummy deliberately retain their artwork.
    private static let syeOverrides: Set<String> = [
        "cc_avion_on", "cc_avion_off", "cc_airdrop_on", "cc_airdrop_off",
        "cc_wifi_on", "cc_wifi_off", "cc_datos_on", "cc_datos_off",
        "cc_bluetooth_on", "cc_bluetooth_off", "cc_hotspot_on", "cc_hotspot_off",
        "cc_vpn_on", "cc_vpn_off", "cc_linterna_on", "cc_linterna_off",
        "cc_rotacion_on", "cc_rotacion_off", "cc_ahorro_on", "cc_ahorro_off",
        "cc_ahorro_charging", "cc_nocturna_on", "cc_nocturna_off", "cc_grabacion_on",
        "cc_grabacion_off", "cc_lector_qr_button", "cc_punto_blanco_on", "cc_punto_blanco_off",
        "cc_oscuro_on", "cc_oscuro_off", "cc_silencio_on", "cc_silencio_off",
        "cc_brillo_min_button", "cc_no_molestar_on", "cc_no_molestar_off", "cc_chatgpt_button",
        "cc_qr_button", "cc_datos_alt_on", "cc_datos_alt_off", "cc_wifi_alt_on",
        "cc_wifi_alt_off", "cc_reloj_off", "cc_datos_router_on", "cc_datos_router_off",
        "cc_renew_signing_active", "cc_renew_signing_button"
    ]
    func symbol(_ original: String) -> String {
        let name = baseSymbol(original)
        return usesMutedPalette ? name + "_muted" : name
    }

    private func baseSymbol(_ original: String) -> String {
        // Glummy controls are deliberately fixed to the normal Pastel scale.
        if original.hasPrefix("cc_glummy_") { return original }
        if isSye && Self.syeOverrides.contains(original) {
            var name = original + "_sye"
            if original == "cc_wifi_on" {
                if usesBlueWiFi { name += "_blue" }
                if usesGreenWiFi { name += "_green" }
            } else if original == "cc_wifi_alt_on" && usesGreenWiFi {
                name += "_green"
            }
            return isLarge ? name + "_xl" : name
        }
        var name = original
        if original == "cc_wifi_on" {
            if usesBlueWiFi { name = "cc_wifi_on_favorites_blue" }
            if usesGreenWiFi { name = "cc_wifi_on_favorites_green" }
        } else if original == "cc_wifi_alt_on" && usesGreenWiFi {
            name = "cc_wifi_alt_on_green"
        } else if isFavorites && Self.favoritesOverrides.contains(original) {
            name += "_favorites"
        }
        return isLarge ? name + "_xl" : name
    }
}

// Same app/extension transport already validated by the charger events.
// No new entitlements, App Groups, network calls or shortcut actions.
@MainActor
enum AppearancePreference {
    private static let key = "grimoire.appearance.v1"
    private static let timestampKey = "grimoire.appearance.timestamp.v1"
    private static let markerPrefix = "grimoire.appearance."
    private static let title = "Grimoire apariencia"

    static var saved: AppearanceMode {
        AppearanceMode.restored(UserDefaults.standard.string(forKey: key) ?? "") ?? .pastel
    }

    private static func events(_ delivered: [UNNotification]) -> [UNNotification] {
        delivered.filter {
            $0.request.identifier.hasPrefix(markerPrefix) &&
            $0.request.content.title == title &&
            AppearanceMode.restored($0.request.content.body) != nil
        }
    }

    static func apply(_ mode: AppearanceMode) async throws {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            throw BridgeError.permission
        }
        let identifier = markerPrefix + UUID().uuidString.lowercased()
        let old = events(await center.deliveredNotifications()).map { $0.request.identifier }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = mode.rawValue
        content.sound = nil
        content.interruptionLevel = .passive
        try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: nil))
        // Do not remove the previous event until a newer one is scheduled.
        // The extension may already have consumed the new event when checked.
        if !old.isEmpty { center.removeDeliveredNotifications(withIdentifiers: old) }
        for _ in 0..<5 {
            if (await center.deliveredNotifications()).contains(where: { $0.request.identifier == identifier }) { break }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        UserDefaults.standard.set(mode.rawValue, forKey: key)
        ControlCenter.shared.reloadAllControls()
    }

    static func current() async -> AppearanceMode {
        let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
        return consume(delivered)
    }

    static func consume(_ list: [UNNotification]) -> AppearanceMode {
        let center = UNUserNotificationCenter.current()
        let delivered = events(list)
        if let event = delivered.max(by: { $0.date < $1.date }),
           let mode = AppearanceMode.restored(event.request.content.body) {
            let stamp = event.date.timeIntervalSince1970
            if stamp >= UserDefaults.standard.double(forKey: timestampKey) {
                UserDefaults.standard.set(mode.rawValue, forKey: key)
                UserDefaults.standard.set(stamp, forKey: timestampKey)
            }
            center.removeDeliveredNotifications(withIdentifiers: delivered.map { $0.request.identifier })
        }
        return saved
    }
}
