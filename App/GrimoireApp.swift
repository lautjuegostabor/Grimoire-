import SwiftUI
import UserNotifications
import WidgetKit
import UIKit
import EventKit

// Foreground delivery must reach Notification Center too; keep all other
// foreground notifications at their existing default presentation behavior.
private final class AppearanceNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AppearanceNotificationDelegate()
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        let request = notification.request
        if request.identifier == RenewalResultNotification.identifier && request.content.title == RenewalResultNotification.title {
            return [.list]
        }
        if request.identifier == "grimoire.signing.warning48" || request.identifier == "grimoire.signing.warning24" {
            return [.list, .banner, .sound]
        }
        if ConnectivityBridge.isActionRequest(request) || FocusChangeBridge.isObservation(request) ||
           (request.identifier == BatteryEventState.marker && request.content.title == BatteryEventState.title) ||
           (request.identifier.hasPrefix("grimoire.appearance.") && request.content.title == "Grimoire apariencia") ||
           (request.identifier.hasPrefix("grimoire.state.snapshot.") && request.content.title == "Grimoire actualización") ||
           (request.identifier.hasPrefix("grimoire.refresh.config.") && request.content.title == "Grimoire configuración") ||
           (request.identifier.hasPrefix("grimoire.external.") && request.content.title == "Grimoire") {
            return [.list]
        }
        return []
    }
}

@main @MainActor struct GrimoireApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = AppearanceNotificationDelegate.shared
        GrimoireSigningSetup.purgeAbandonedSetup()
        PairingStateDiagnostic.purgeAbandoned()
        GrimoireSigning.shared.register()
        GrimoireWidgetShortcuts.updateAppShortcutParameters()
    }
    var body: some Scene { WindowGroup { SetupView() } }
}
@MainActor
struct SetupView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var setup = GrimoireSigningSetup()
    @ObservedObject private var signing = GrimoireSigning.shared
    @State private var appearance = AppearancePreference.saved
    @State private var appearanceBusy = false
    @State private var appearanceStatus = ""
    @State private var helpStatus = ""
    @State private var controlStatus = ""
    @State private var copied: String?
    @State private var cleaning = false

    private enum Page: String, Hashable { case design, controls, widgets, signature, help }
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    private var background: Color { colorScheme == .dark ? Color(white: 0.07) : Color(white: 0.96) }
    private var surface: Color { colorScheme == .dark ? Color(white: 0.14) : .white }
    private var ink: Color { colorScheme == .dark ? .white : Color(white: 0.07) }
    private var inverseInk: Color { colorScheme == .dark ? Color(white: 0.07) : .white }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Grimoire").font(.system(size: 34, weight: .bold)).accessibilityAddTraits(.isHeader)
                        Spacer()
                        if let url = Bundle.main.url(forResource: "brand-frieren", withExtension: "png"),
                           let picture = UIImage(contentsOfFile: url.path) {
                            Image(uiImage: picture).resizable().interpolation(.high).scaledToFit().frame(width: 56, height: 56)
                                .accessibilityHidden(true)
                        }
                    }
                    editorialCard("Personalizá tu iPhone.", subtitle: "PERSONALIZACIÓN", image: "header-home")
                    Text("Explorar").font(.headline)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        link(.design, "Diseño", "paintpalette", false, "Packs y estilos")
                        link(.controls, "Controles y atajos", "slider.horizontal.3", true, "Tus acciones")
                        link(.widgets, "Widgets", "widget.catalog", false, "Colección de diseños")
                        link(.signature, "Firma", "signature", true, "Renovación de perfiles")
                        link(.help, "Ayuda", "questionmark.circle", false, "Configuración")
                    }
                    Text("Versión " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(20)
            }
            .background(background)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Page.self) { page in
                switch page {
                case .design: designPage
                case .controls: controlsPage
                case .widgets: GrimoireWidgetsPage()
                case .signature: signaturePage
                case .help: helpPage
                }
            }
        }
        .font(.system(.body, design: .default))
        .tint(ink)
        .toggleStyle(GrimoireToggleStyle())
        .task { WidgetMaterialRecovery.requestAfterUpdate() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
            guard scenePhase == .active, EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return }
            for kind in HelloEventPolicy.kinds { WidgetCenter.shared.reloadTimelines(ofKind: kind) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                // Preserve the original activation refresh; the system may have changed outside the app.
                ControlCenter.shared.reloadAllControls()
                GrimoireSigning.shared.update()
                GrimoireSigning.shared.schedule()
            }
        }
    }

    private func header(_ name: String) -> some View {
        Text(name + ".").font(.system(size: 35, weight: .bold))
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // The JPEG is bundled byte-for-byte. Keep the displayed image at or below
    // its native pixel density instead of magnifying a portrait to screen width.
    private func editorialCard(_ title: String, subtitle: String, image: String) -> some View {
        let cardInk = colorScheme == .dark ? Color(white: 0.07) : Color.white
        let cardBackground = colorScheme == .dark ? Color(white: 0.90) : Color(white: 0.08)
        return GeometryReader { g in
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 9) {
                    Text(subtitle).font(.system(size: 10, weight: .semibold)).tracking(1.2).foregroundStyle(cardInk.opacity(0.72))
                    Text(title).font(.system(size: 23, weight: .bold)).foregroundStyle(cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    // Editorial decoration is not a button.
                }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
                if let url = Bundle.main.url(forResource: image, withExtension: "jpg"),
                   let picture = UIImage(contentsOfFile: url.path) {
                    let width = min(g.size.width * 0.51, picture.size.width / max(displayScale, 1))
                    Image(uiImage: picture).resizable().interpolation(.high).scaledToFill()
                        .frame(width: width, height: g.size.height, alignment: .center).clipped()
                        .accessibilityHidden(true)
                }
            }
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 21))
        }.frame(height: 188)
    }

    private func link(_ page: Page, _ title: String, _ symbol: String, _ dark: Bool, _ subtitle: String) -> some View {
        let darkSurface = colorScheme == .dark ? !dark : dark
        let cardInk = darkSurface ? Color.white : Color(white: 0.07)
        let cardBackground = darkSurface
            ? Color(white: colorScheme == .dark ? 0.14 : 0.10)
            : Color(white: colorScheme == .dark ? 0.90 : 1.0)
        return NavigationLink(value: page) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    PlumpyIcon(symbol, size: 31, lightInk: darkSurface)
                    Spacer()
                }
                Spacer(minLength: 4)
                Text(title).font(.system(size: 17, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                Text(subtitle).font(.caption).opacity(0.68)
            }.foregroundStyle(cardInk)
                .frame(maxWidth: .infinity, minHeight: 126, alignment: .leading)
                .padding(16)
                .background(cardBackground, in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(.plain)
    }

    private func panel<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16).background(surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private func action(_ title: String, symbol: String, busy: Bool = false, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack {
                if busy { ProgressView().controlSize(.small) } else { PlumpyIcon(symbol, lightInk: colorScheme == .light) }
                Text(title).fontWeight(.medium)
                Spacer()
            }.padding(.horizontal, 14).frame(minHeight: 44).foregroundStyle(inverseInk)
                .background(ink, in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain).disabled(busy).opacity(busy ? 0.65 : 1)
    }

    private var designPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header("Diseño")
                editorialCard("Elegí tu estilo.", subtitle: appearance.isSye ? "COLECCIÓN SYE V1" : "COLECCIÓN PLUMPY", image: "header-controls")
                panel {
                    Text("Familia de iconos").font(.headline)
                    Picker("Familia de iconos", selection: Binding(
                        get: { appearance.family },
                        set: { value in var next = appearance; next.family = value; selectAppearance(next) }
                    )) {
                        ForEach(AppearanceMode.Family.allCases, id: \.self) { value in
                            Text(value.title).tag(value)
                        }
                    }.pickerStyle(.segmented)
                    Divider()
                    Text("Tratamiento").font(.headline)
                    Picker("Tratamiento", selection: Binding(
                        get: { appearance.treatment },
                        set: { value in var next = appearance; next.treatment = value; selectAppearance(next) }
                    )) {
                        ForEach(AppearanceMode.Treatment.allCases, id: \.self) { value in
                            Text(value.title).tag(value)
                        }
                    }.pickerStyle(.segmented)
                    Divider()
                    if appearance.usesMutedPalette {
                        Text("Wi-Fi verde salvia · Datos azul acero · Bluetooth violeta").font(.caption).foregroundStyle(.secondary)
                    } else {
                    Text("Color del Wi-Fi").font(.headline)
                    Picker("Color del Wi-Fi", selection: Binding(
                        get: { appearance.wifiColor },
                        set: { value in var next = appearance; next.wifiColor = value; selectAppearance(next) }
                    )) {
                        ForEach(AppearanceMode.WiFiColor.allCases, id: \.self) { value in
                            Text(value.title).tag(value)
                        }
                    }.pickerStyle(.segmented)
                    }
                    Divider()
                    Text("Tamaño de los iconos").font(.headline)
                    Picker("Tamaño de los iconos", selection: Binding(
                        get: { appearance.iconSize },
                        set: { value in var next = appearance; next.iconSize = value; selectAppearance(next) }
                    )) {
                        ForEach(AppearanceMode.IconSize.allCases, id: \.self) { value in
                            Text(value.title).tag(value)
                        }
                    }.pickerStyle(.segmented)
                    Text("Glummy conserva su tamaño normal y su geometría. Nocturna aplica su propia paleta.").font(.caption).foregroundStyle(.secondary)
                }.disabled(appearanceBusy)
                controlThemePreview(appearance)
                if appearanceBusy { ProgressView("Aplicando diseño…").controlSize(.small) }
                if !appearanceStatus.isEmpty { Text(appearanceStatus).font(.footnote).foregroundStyle(.secondary) }
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
        .onAppear { appearance = AppearancePreference.saved }
    }

    private func controlThemePreview(_ mode: AppearanceMode) -> some View {
        let syeSamples: [(String, Bool)] = [
            ("cc_wifi_on", true), ("cc_datos_on", true), ("cc_wifi_alt_on", true), ("cc_datos_alt_on", true),
            ("cc_wifi_off", false), ("cc_datos_off", false), ("cc_wifi_alt_off", false), ("cc_datos_alt_off", false),
            ("cc_ahorro_off", false), ("cc_ahorro_on", false), ("cc_ahorro_charging", false), ("cc_airdrop_off", false),
            ("cc_oscuro_off", false), ("cc_punto_blanco_off", false), ("cc_lector_qr_button", false), ("cc_chatgpt_button", false),
            ("cc_rotacion_off", false), ("cc_rotacion_on", false), ("cc_no_molestar_off", false), ("cc_silencio_off", false),
            ("cc_silencio_on", true), ("cc_brillo_min_button", false), ("cc_avion_on", true), ("cc_bluetooth_off", false),
            ("cc_hotspot_off", false), ("cc_vpn_off", false), ("cc_linterna_off", false), ("cc_nocturna_off", false),
            ("cc_grabacion_off", false), ("cc_qr_button", false), ("cc_reloj_off", false), ("cc_datos_router_off", false),
            ("cc_renew_signing_button", false)
        ]
        let samples = mode.isSye ? syeSamples : [
            ("cc_avion_on", true), ("cc_wifi_on", true), ("cc_bluetooth_on", true), ("cc_datos_on", true),
            ("cc_airdrop_off", false), ("cc_linterna_off", false), ("cc_ahorro_on", true), ("cc_hotspot_off", false),
            ("cc_rotacion_on", true), ("cc_vpn_off", false), ("cc_no_molestar_on", true), ("cc_reloj_off", false)
        ]
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(58), spacing: 10), count: 4), spacing: 10) {
            ForEach(samples.indices, id: \.self) { index in
                let sample = samples[index]
                Image(mode.symbol(sample.0))
                    .renderingMode(.original)
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 37))
                    .frame(width: 58, height: 58)
                    .background(mode.usesMutedPalette ? Color(red: 44.0/255, green: 44.0/255, blue: 56.0/255) : (sample.1 ? Color(white: 0.85) : Color(white: 0.32)), in: Circle())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.22), in: RoundedRectangle(cornerRadius: 16))
        .allowsHitTesting(false)
    }

    private func selectAppearance(_ mode: AppearanceMode) {
        guard !appearanceBusy, mode != appearance else { return }
        appearance = mode
        applyAppearance(mode)
    }

    private var groups: [(String, [String])] {
        [("Conectividad", ["avion","airdrop","wifi","wifi_alt","wifi_glummy_black","wifi_glummy_blue","datos","datos_alt","datos_router","datos_glummy","bluetooth","hotspot","vpn"]),
         ("Pantalla", ["rotacion","nocturna","punto_blanco","oscuro"]),
         ("Sistema", ["ahorro","linterna","silencio","no_molestar"]),
         ("Acciones rápidas", ["lector_qr","qr","chatgpt","chatgpt_r2","chatgpt_taco","reloj","brillo_min","refresh_stark","refresh_fantasy","renovar_firma"])]
    }

    private var controlsPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header("Controles y atajos")
                editorialCard("Tus acciones.", subtitle: "GRIMORIO", image: "header-grimoire")
                panel {
                    action("Recargar controles", symbol: "arrow.clockwise.circle") {
                        ControlCenter.shared.reloadAllControls()
                        controlStatus = "Recarga solicitada a las " + Date().formatted(date: .omitted, time: .standard) + ". No confirma los estados."
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                    if !controlStatus.isEmpty { Text(controlStatus).font(.caption).foregroundStyle(.secondary) }
                    action("Consultar y actualizar estados", symbol: "arrow.clockwise") {
                        Task { @MainActor in
                            do {
                                let result = try await GlobalStateStore.run(style: colorScheme == .dark ? .dark : .light, diagnostic: true)
                                controlStatus = result.text + "\nRecarga solicitada; estados desconocidos conservados."
                            } catch { controlStatus = error.localizedDescription }
                        }
                    }
                    NavigationLink {
                        ControlSyncSettingsView()
                    } label: {
                        PlumpyLabel("Configurar sincronización", icon: "gear")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                }
                ForEach(groups, id: \.0) { group in
                    controlGroup(group)
                }
                Text("Grabar pantalla: utilizá el control de Apple.").font(.caption).foregroundStyle(.secondary)
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
    }

    private func controlGroup(_ group: (String, [String])) -> some View {
        panel {
            Text(group.0).font(.headline)
            ForEach(group.1.compactMap { ControlSpec.find($0) }) { spec in
                NavigationLink {
                    controlDetail(spec)
                } label: {
                    HStack {
                        if spec.off.hasPrefix("cc_glummy_") {
                            Image(spec.off).symbolRenderingMode(.palette)
                                .foregroundStyle(ink, Color.gray)
                                .font(.system(size: 26)).frame(width: 26, height: 26)
                                .accessibilityHidden(true)
                        } else {
                            PlumpyIcon(spec.off, size: 26)
                        }
                        Text(spec.galleryName).foregroundStyle(.primary)
                        Spacer()
                        PlumpyIcon("chevron.right", size: 15).foregroundStyle(.secondary)
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.plain)
                if spec.id != group.1.last { Divider() }
            }
        }
    }

    private func controlDetail(_ spec: ControlSpec) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header(spec.galleryName)
                panel {
                    Text(spec.isToggle ? "Interruptor" : "Acción rápida").font(.headline)
                    Text(description(spec)).font(.subheadline)
                    if !spec.requestTokens.isEmpty { Text("Códigos de Atajos").font(.headline) }
                    ForEach(spec.requestTokens, id: \.self) { token in
                        HStack {
                            Text(token).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                            Spacer()
                            Button {
                                UIPasteboard.general.string = token
                                copied = token
                                UINotificationFeedbackGenerator().notificationOccurred(.success)
                            } label: {
                                PlumpyLabel(copied == token ? "Copiado" : "Copiar", icon: copied == token ? "checkmark" : "doc.on.doc")
                                    .font(.caption)
                            }.buttonStyle(.borderless)
                        }
                    }
                    if spec.id.hasPrefix("refresh_") {
                        Text("No requiere otro atajo. Consulta las fuentes disponibles y conserva los estados sin verificar.").font(.caption).foregroundStyle(.secondary)
                    } else if spec.id == "renovar_firma" {
                        Text("En Atajos: conectá LocalDevVPN por nombre, ejecutá Renovar perfiles de Grimoire, desconectá ese mismo perfil y comprobá la desconexión con Buscar VPN (nombre LocalDevVPN) y finalizá la solicitud con su identificador. La rama renovar_firma_off solo desconecta ese perfil y finaliza la solicitud.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text(spec.usesLegacyAlternation ? "Conservá la acción de alternar de tu automatización actual." : "Conservá los códigos y acciones existentes. Los sufijos _on y _off requieren activar o desactivar explícitamente.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
    }

    private func description(_ spec: ControlSpec) -> String {
        switch spec.id {
        case "airdrop": return "Cambia la recepción entre Todos durante 10 minutos y Recepción desactivada."
        case "ahorro": return "Cambia el modo de bajo consumo y muestra el indicador de carga."
        case "nocturna": return "Activa o desactiva Night Shift."
        case "punto_blanco": return "Activa o desactiva Reducir punto blanco."
        case "silencio": return "Cambia el modo silencio; no modifica el volumen multimedia."
        case "qr", "lector_qr": return "Abre el lector QR. En Atajos, finalizá la solicitud antes de abrir el lector."
        case "brillo_min": return "Establece el brillo al 0 %."
        case "chatgpt", "chatgpt_r2", "chatgpt_taco": return "Abre ChatGPT mediante la misma automatización existente."
        case "reloj": return "Abre la app Reloj. En tu automatización, añadí el código reloj y la acción Abrir app → Reloj."
        case "renovar_firma": return "Activa LocalDevVPN y renueva los tres perfiles. Al finalizar, notifica el resultado, desconecta ese perfil de VPN y apaga el control mediante la automatización. Si iOS interrumpe Atajos, desconectá la VPN manualmente."
        case "refresh_stark", "refresh_fantasy": return "Consulta los estados disponibles sin cambiar ajustes; actualiza los controles y conserva los desconocidos."
        default: return "Cambia " + spec.name + " mediante Atajos."
        }
    }

    private var signaturePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header("Firma")
                editorialCard("Todo en orden.", subtitle: "FIRMA", image: "header-help")
                panel { SigningPanel() }
                if !signing.configured {
                    panel { GrimoireSigningSetupPanel(setup: setup) }
                } else {
                    NavigationLink {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) {
                                header("Configuración de firma")
                                panel { GrimoireSigningSetupPanel(setup: setup) }
                            }.padding(20)
                        }.background(background)
                    } label: { PlumpyLabel("Configurar otra sesión", icon: "person.badge.key").frame(maxWidth: .infinity, alignment: .leading) }
                    .padding(16).background(surface, in: RoundedRectangle(cornerRadius: 20))
                }
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
    }

    private var helpPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header("Ayuda")
                editorialCard("A tu ritmo.", subtitle: "GUÍA", image: "header-signature-crop")
                panel { GrimoirePermissionsPanel() }
                panel {
                    Text("Manual de configuración").font(.headline)
                    Text("Guía completa de Grimoire, con instrucciones y enlaces para configurar Atajos, controles y firma. Disponible sin conexión.").font(.subheadline).foregroundStyle(.secondary)
                    NavigationLink {
                        GrimoireManualView()
                    } label: {
                        PlumpyLabel("Abrir manual", icon: "doc.text")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }.buttonStyle(.plain)
                    Group {
                        ShareLink(item: GrimoireManualView.guide) {
                            Label("Compartir manual", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        }.buttonStyle(.plain)
                    }
                }
                panel {
                    Text("Solución de problemas").font(.headline)
                    NavigationLink {
                        GrimoireDiagnosticView()
                    } label: {
                        PlumpyLabel("Diagnóstico integral", icon: "stethoscope")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    action("Reaplicar apariencia", symbol: "paintpalette", busy: appearanceBusy) { applyAppearance(appearance) }
                    if !appearanceStatus.isEmpty { Text(appearanceStatus).font(.caption).foregroundStyle(.secondary) }
                    action("Limpiar avisos de Grimoire", symbol: "bell.slash", busy: cleaning) {
                        cleaning = true
                        Task { @MainActor in
                            await ConnectivityBridge.clearDeliveredRequests()
                            await GlobalStateStore.clearMarkers()
                            helpStatus = "Limpieza solicitada a las " + Date().formatted(date: .omitted, time: .standard) + "."
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            cleaning = false
                        }
                    }
                    if !helpStatus.isEmpty { Text(helpStatus).font(.caption).foregroundStyle(.secondary) }
                }
                Link(destination: URL(string: "https://icons8.com")!) {
                    PlumpyLabel("Iconos Plumpy por Icons8", icon: "arrow.up.right")
                        .font(.caption).frame(maxWidth: .infinity, alignment: .leading)
                }.foregroundStyle(.secondary)
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
    }

    private func applyAppearance(_ mode: AppearanceMode) {
        guard !appearanceBusy else { return }
        appearanceBusy = true
        appearanceStatus = "Aplicando…"
        Task { @MainActor in
            defer { appearanceBusy = false }
            do {
                try await AppearancePreference.apply(mode)
                appearance = AppearancePreference.saved
                appearanceStatus = "Cambio enviado a iOS."
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } catch {
                appearance = AppearancePreference.saved
                appearanceStatus = error.localizedDescription
            }
        }
    }
}
