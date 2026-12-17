import SwiftUI
import WidgetKit
import AppIntents
import UIKit
import UserNotifications

private enum ControlState {
    static func read(_ id: String) -> Bool {
        if id == "ahorro" { return ProcessInfo.processInfo.isLowPowerModeEnabled }
        if id == "grabacion" { return false }
        if id == "wifi", UserDefaults.standard.object(forKey: "grimoire.native.wifi") == nil {
            return UserDefaults.standard.bool(forKey: "grimoire.wifi.plumpy.v3.enabled")
        }
        return UserDefaults.standard.bool(forKey: "grimoire.native." + id)
    }
    @MainActor static func write(_ id: String, _ value: Bool) {
        guard id != "ahorro", id != "grabacion" else { return }
        GlobalStateStore.recordAction(id, value: value)
    }
}

struct ControlSnapshot {
    let enabled: Bool
    let charging: Bool
    let appearance: AppearanceMode
}
struct NativeValueProvider: ControlValueProvider {
    let id: String
    var previewValue: ControlSnapshot { .init(enabled: false, charging: false, appearance: .pastel) }
    func currentValue() async throws -> ControlSnapshot {
        await ProviderSnapshot.read(ControlSpec.spec(id).stateID)
    }
}
struct AppearanceValueProvider: ControlValueProvider {
    var previewValue: AppearanceMode { .pastel }
    func currentValue() async throws -> AppearanceMode {
        await ProviderSnapshot.readAppearance()
    }
}
@MainActor private enum ProviderSnapshot {
    // Share an in-flight notification fetch between concurrently evaluated
    // controls. Do not cache native state, or reuse a completed fetch.
    private static var notificationRead: Task<[UNNotification], Never>?
    private static func readNotifications() async -> [UNNotification] {
        if let pending = notificationRead { return await pending.value }
        let pending = Task { @MainActor in
            let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
            GlobalStateStore.consume(delivered)
            FocusChangeBridge.consume(delivered)
            ConnectivityBridge.removeStaleRequests(delivered)
            _ = AppearancePreference.consume(delivered)
            notificationRead = nil
            return delivered
        }
        notificationRead = pending
        return await pending.value
    }
    static func readAppearance() async -> AppearanceMode {
        _ = await readNotifications()
        return AppearancePreference.saved
    }
    static func read(_ id: String) async -> ControlSnapshot {
        let delivered = await readNotifications()
        let appearance = AppearancePreference.saved
        if id == "renovar_firma" {
            return .init(enabled: SigningCycleIndicator.active(delivered), charging: false, appearance: appearance)
        }
        let charging = id == "ahorro" ? await BatteryEventState.resolve(delivered) : false
        // The same source policy used by the full state audit. Do not
        // perform every diagnostic query for each individual control.
        let started = Date().timeIntervalSince1970
        var live = GlobalStateStore.hasRecentAction(id) ? nil : await LocalStateReaders.liveState(id)
        if id != "ahorro", let value = live,
           !GlobalStateStore.recordObservation(id, value: value, started: started) {
            // A later observation or action arrived while this reader was waiting.
            live = nil
        }
        return .init(enabled: live ?? ControlState.read(id), charging: charging, appearance: appearance)
    }
}
struct GrimoireNativeToggleIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Cambiar ajuste Grimoire"
    static let isDiscoverable = false
    static var openAppWhenRun: Bool = false
    @Parameter(title: "Control") var id: String
    @Parameter(title: "Activado") var value: Bool
    init() {}
    init(id: String) { self.id = id }
    @MainActor func perform() async throws -> some IntentResult {
        guard let spec = ControlSpec.find(id), spec.isToggle else { throw BridgeError.invalidSetting }
        guard id != "grabacion" else { throw BridgeError.unsupportedRecording }
        if id == "renovar_firma" {
            let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
            if SigningCycleIndicator.active(delivered) {
                ControlCenter.shared.reloadControls(ofKind: spec.kind)
                return .result()
            }
            try await ConnectivityBridge.send(spec.request(true)) {
                ControlCenter.shared.reloadControls(ofKind: spec.kind)
            }
            return .result()
        }
        // While charging the battery symbol remains visually active; the action still toggles real low-power mode.
        let requested = id == "ahorro" ? !ProcessInfo.processInfo.isLowPowerModeEnabled : value
        try await ConnectivityBridge.send(spec.request(requested)) {
            ControlState.write(spec.stateID, requested)
            for kind in ControlSpec.kinds(for: spec.request(requested)) { ControlCenter.shared.reloadControls(ofKind: kind) }
        }
        return .result()
    }
}

private enum ControlPalette {
    static let blue = Color(red: 0.45, green: 0.66, blue: 0.85)
    static let green = Color(red: 0.45, green: 0.73, blue: 0.62)
    static let red = Color(red: 0.79, green: 0.49, blue: 0.52)
    static let yellow = Color(red: 0.80, green: 0.69, blue: 0.42)
    static func tint(_ id: String, charging: Bool, appearance: AppearanceMode) -> Color {
        if appearance.usesMutedPalette {
            switch id {
            case "wifi", "wifi_alt", "hotspot", "renovar_firma":
                return Color(red: 132.0/255, green: 161.0/255, blue: 123.0/255)
            case "datos", "datos_alt", "datos_router", "datos_glummy", "wifi_glummy_blue", "airdrop", "vpn", "linterna":
                return Color(red: 120.0/255, green: 155.0/255, blue: 197.0/255)
            case "bluetooth":
                return Color(red: 129.0/255, green: 112.0/255, blue: 207.0/255)
            case "rotacion", "grabacion", "silencio", "no_molestar":
                return Color(red: 190.0/255, green: 116.0/255, blue: 122.0/255)
            case "ahorro":
                if charging { return Color(red: 132.0/255, green: 161.0/255, blue: 123.0/255) }
                if appearance.isSye { return Color(red: 190.0/255, green: 116.0/255, blue: 122.0/255) }
                return Color(red: 204.0/255, green: 172.0/255, blue: 100.0/255)
            case "punto_blanco", "nocturna":
                return Color(red: 204.0/255, green: 172.0/255, blue: 100.0/255)
            default:
                return Color(red: 156.0/255, green: 156.0/255, blue: 164.0/255)
            }
        }
        if id == "renovar_firma" { return green }
        if id == "wifi_glummy_black" { return .black }
        if id == "wifi_glummy_blue" { return blue }
        if appearance.isSye && id == "ahorro" {
            return charging ? green : Color(red: 237.0/255, green: 137.0/255, blue: 139.0/255)
        }
        if appearance.usesOriginalBlack && !(id == "wifi" && appearance.wifiColor != .black) { return .black }
        if id == "ahorro" && charging { return green }
        switch id {
        case "wifi", "wifi_alt":
            if appearance.usesGreenWiFi { return green }
            if appearance.usesBlueWiFi || id == "wifi_alt" { return blue }
            return .black
        case "airdrop", "bluetooth", "vpn", "linterna": return blue
        case "datos", "datos_alt", "datos_router", "datos_glummy", "hotspot": return green
        case "rotacion", "grabacion", "silencio", "no_molestar": return red
        case "ahorro", "punto_blanco", "nocturna": return yellow
        default: return .black
        }
    }
}

@MainActor
private struct NativeToggle {
    let id: String
    var body: some ControlWidgetConfiguration {
        let spec = ControlSpec.spec(id)
        return StaticControlConfiguration(kind: spec.kind, provider: NativeValueProvider(id: id)) { snapshot in
            ControlWidgetToggle(LocalizedStringResource(stringLiteral: spec.name), isOn: snapshot.enabled || (id == "ahorro" && snapshot.charging), action: GrimoireNativeToggleIntent(id: id)) { enabled in
                Label {
                    Text(snapshot.charging && id == "ahorro" ? "Cargando" : (enabled ? "Activado" : "Desactivado"))
                } icon: {
                    if id == "renovar_firma" && !snapshot.appearance.isSye && !snapshot.appearance.usesMutedPalette {
                        Image(snapshot.appearance.symbol(enabled ? (spec.on ?? spec.off) : spec.off))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(
                                enabled ? Color(red: 167.0/255, green: 204.0/255, blue: 181.0/255) : .white,
                                enabled ? Color(red: 108.0/255, green: 175.0/255, blue: 134.0/255) : Color(white: 0.40)
                            )
                    } else if id == "wifi" && enabled && snapshot.appearance.wifiColor == .black && !snapshot.appearance.isSye && !snapshot.appearance.usesMutedPalette {
                        Image(snapshot.appearance.symbol("cc_wifi_on"))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(Color(red: 32.0/255, green: 32.0/255, blue: 32.0/255),
                                             Color(red: 166.0/255, green: 166.0/255, blue: 166.0/255))
                    } else {
                        Image(snapshot.appearance.symbol(snapshot.charging && id == "ahorro" ? "cc_ahorro_charging" : (enabled ? (spec.on ?? spec.off) : spec.off)))
                            .renderingMode(.original)
                            .symbolRenderingMode(.multicolor)
                    }
                }
            }.tint(ControlPalette.tint(id, charging: snapshot.charging, appearance: snapshot.appearance))
        }.disablesControlStateCaching().displayName(LocalizedStringResource(stringLiteral: spec.galleryName))
        .description(LocalizedStringResource(stringLiteral: id == "grabacion" ? "Sin acción nativa verificada. Usá Grabar pantalla de iOS." : "Control personalizado de Grimoire."))
    }
}
@MainActor
private struct NativeButton {
    let id: String
    var body: some ControlWidgetConfiguration {
        let spec = ControlSpec.spec(id)
        return StaticControlConfiguration(kind: spec.kind, provider: AppearanceValueProvider()) { appearance in
            ControlWidgetButton(action: GrimoireExecuteControlIntent(setting: spec.token)) {
                Label {
                    Text(id == "renovar_firma" ? "Renovar" : (id == "brillo_min" ? "Ejecutar" : "Abrir"))
                } icon: {
                    if id == "chatgpt" && !appearance.isFavorites && !appearance.isSye && !appearance.usesMutedPalette {
                        // The coffee glyph has two separate solid paths (cup and lid/face).
                        // Use the explicit palette technique already used by the Wi-Fi symbol.
                        Image(appearance.symbol(spec.off))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(Color(white: 0.40), Color.white)
                    } else {
                        Image(appearance.symbol(spec.off))
                            .renderingMode(.original)
                            .symbolRenderingMode(.multicolor)
                    }
                }
            }
        }.displayName(LocalizedStringResource(stringLiteral: spec.name))
        .description(LocalizedStringResource(stringLiteral: id == "renovar_firma" ? "Activa la VPN de desarrollo mediante tu automatización y solicita renovar los tres perfiles de Grimoire." : "Ejecuta la acción asociada en Atajos."))
    }
}

struct RegisteredControl1: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "avion").body }
}
struct RegisteredControl2: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "airdrop").body }
}
struct RegisteredControl3: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "wifi").body }
}
struct RegisteredControl4: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "datos").body }
}
struct RegisteredControl5: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "bluetooth").body }
}
struct RegisteredControl6: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "hotspot").body }
}
struct RegisteredControl7: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "vpn").body }
}
struct RegisteredControl8: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "linterna").body }
}
struct RegisteredControl9: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "rotacion").body }
}
struct RegisteredControl10: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "ahorro").body }
}
struct RegisteredControl11: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "nocturna").body }
}
struct RegisteredControl12: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "grabacion").body }
}
struct RegisteredControl13: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "lector_qr").body }
}
struct RegisteredControl14: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "punto_blanco").body }
}
struct RegisteredControl15: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "oscuro").body }
}
struct RegisteredControl16: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "silencio").body }
}
struct RegisteredControl17: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "brillo_min").body }
}
struct RegisteredControl18: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "no_molestar").body }
}
struct RegisteredControl19: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "chatgpt").body }
}
struct RegisteredControl20: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "qr").body }
}

@MainActor private struct RefreshControl {
    let id: String
    var body: some ControlWidgetConfiguration {
        let spec = ControlSpec.spec(id)
        return StaticControlConfiguration(kind: spec.kind, provider: AppearanceValueProvider()) { appearance in
            ControlWidgetButton(action: GrimoireRefreshSystemStatesIntent()) {
                if appearance.usesOriginalBlack {
                    Label("Actualizar", image: appearance.symbol(spec.off))
                        .symbolRenderingMode(.multicolor)
                } else {
                    Label {
                        Text("Actualizar")
                    } icon: {
                        Image(appearance.symbol(spec.off))
                            .renderingMode(.original)
                            .symbolRenderingMode(.multicolor)
                    }
                }
            }
        }.displayName(LocalizedStringResource(stringLiteral: spec.name))
         .description("Consulta los estados disponibles y actualiza los controles. Conserva los estados no verificados.")
    }
}
struct RegisteredControl21: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "chatgpt_r2").body }
}
struct RegisteredControl22: ControlWidget {
    var body: some ControlWidgetConfiguration { RefreshControl(id: "refresh_stark").body }
}
struct RegisteredControl23: ControlWidget {
    var body: some ControlWidgetConfiguration { RefreshControl(id: "refresh_fantasy").body }
}
struct RegisteredControl24: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "datos_alt").body }
}
struct RegisteredControl25: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "wifi_alt").body }
}
struct RegisteredControl26: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "chatgpt_taco").body }
}
struct RegisteredControl27: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeButton(id: "reloj").body }
}
struct RegisteredControl28: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "datos_router").body }
}
struct RenewSigningControl: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "renovar_firma").body }
}
struct SystemControlsA: WidgetBundle {
    var body: some Widget {
        RegisteredControl1()
        RegisteredControl2()
        RegisteredControl3()
        RegisteredControl4()
        RegisteredControl5()
        RegisteredControl6()
        RegisteredControl7()
        RegisteredControl8()
        RegisteredControl9()
        RegisteredControl10()
    }
}
struct SystemControlsB: WidgetBundle {
    var body: some Widget {
        RegisteredControl11()
        RegisteredControl12()
        RegisteredControl13()
        RegisteredControl14()
        RegisteredControl15()
        RegisteredControl16()
        RegisteredControl17()
        RegisteredControl18()
        RegisteredControl19()
        RegisteredControl20()
    }
}

struct SystemControlsC: WidgetBundle {
    var body: some Widget {
        RegisteredControl21()
        RegisteredControl22()
        RegisteredControl23()
        RegisteredControl24()
        RegisteredControl25()
        RegisteredControl26()
        RegisteredControl27()
        RegisteredControl28()
        RenewSigningControl()
    }
}

struct GlummyWiFiBlackControl: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "wifi_glummy_black").body }
}
struct GlummyWiFiBlueControl: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "wifi_glummy_blue").body }
}
struct GlummyDataControl: ControlWidget {
    var body: some ControlWidgetConfiguration { NativeToggle(id: "datos_glummy").body }
}
struct SystemControlsD: WidgetBundle {
    var body: some Widget {
        GlummyWiFiBlackControl()
        GlummyWiFiBlueControl()
        GlummyDataControl()
    }
}

@main struct GrimoireBundle: WidgetBundle {
    var body: some Widget {
        SystemControlsA().body
        SystemControlsB().body
        SystemControlsC().body
        SystemControlsD().body
    }
}
