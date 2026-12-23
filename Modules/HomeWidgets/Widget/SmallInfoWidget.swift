import SwiftUI
import WidgetKit
import AppIntents
import UIKit
import CoreText

// Shared 240-point header geometry. Preserve the approved Hello placement.
enum InfoHeaderLayout {
    static let side: CGFloat = 240
    static let leading: CGFloat = 35
    static let centerY: CGFloat = 21
    static let helloWidth: CGFloat = 49
    static let helloHeight: CGFloat = 16
    static let titleWidth: CGFloat = 190
    static let titleHeight: CGFloat = 24
    static let titleCenterX = leading + titleWidth / 2
    // The calendar asset has a centered 72px-wide silhouette in a 96px canvas.
    static let calendarIconSize: CGFloat = 21
    static let calendarIconCenterX = side - leading - calendarIconSize * 0.75 / 2
    // Its alpha centroid lies at y=41.4 of 96; compensate optically.
    static let calendarIconCenterY = centerY + calendarIconSize * (47.5 - 41.4) / 96
}

enum InfoFinish {
    case color, pastel, liquid, crystal
    var outerColor: Color { self == .pastel ? Color(red: 45/255, green: 44/255, blue: 50/255) : Color(red: 57/255, green: 64/255, blue: 80/255) }
    var innerColor: Color { self == .pastel ? Color(red: 51/255, green: 51/255, blue: 63/255) : Color(red: 70/255, green: 77/255, blue: 95/255) }
    var defaultOuter: Double {
        switch self { case .color: return 0.85; case .pastel: return 1; case .liquid: return 0.45; case .crystal: return 0.15 }
    }
    var defaultInner: Double {
        switch self { case .color: return 0.95; case .pastel: return 1; case .liquid: return 0.55; case .crystal: return 0.25 }
    }
}
enum HelloLayout: String, AppEnum {
    case normal, simplified, largerClock
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Diseño"
    static var caseDisplayRepresentations: [HelloLayout: DisplayRepresentation] = [
        .normal: "Normal",
        .simplified: "Simplificado",
        .largerClock: "Reloj ampliado"
    ]
}

#if GRIMOIRE_HOST
// Preview-only values: not registered as App Intents.
struct SmallInfoConfiguration {
    var plumpy = false
    // Keep the old stored flag so widgets configured before this update retain their mode.
    var simplified = false
    var layout: HelloLayout = .normal
    var usesSimplifiedLayout: Bool { (layout ?? (simplified ? .simplified : .normal)) == .simplified }
    var usesLargerClock: Bool { layout == .largerClock }
    var showHello: Bool = true
    var japanese: Bool = false
    var pastelWeather: Bool = false
    var outer: AlbumOpacity? = nil
    var inner: AlbumOpacity? = nil
    var home: SystemShortcut? = nil
    var clock: SystemShortcut? = nil
    var calendar: SystemShortcut? = nil
    var event: SystemShortcut? = nil
    var weather: SystemShortcut? = nil
}
#else
struct SmallInfoConfiguration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Hello"
    @Parameter(title: "Paleta Plumpy", default: false) var plumpy: Bool
    // Legacy value remains stored for compatibility with existing widget configurations.
    @Parameter(title: "Compatibilidad: diseño simplificado anterior", default: false) var simplified: Bool
    @Parameter(title: "Diseño", default: .normal) var layout: HelloLayout
    var usesSimplifiedLayout: Bool { layout == .simplified || (layout == .normal && simplified) }
    var usesLargerClock: Bool { layout == .largerClock }
    @Parameter(title: "Mostrar Hello", default: true) var showHello: Bool
    @Parameter(title: "Mostrar こんにちは", default: false) var japanese: Bool
    @Parameter(title: "Todos los iconos en colores Grimoire", default: false) var pastelWeather: Bool
    @Parameter(title: "Opacidad exterior (automática si vacía)") var outer: AlbumOpacity?
    @Parameter(title: "Opacidad interior (automática si vacía)") var inner: AlbumOpacity?
    @Parameter(title: "Acción Hello") var home: SystemShortcut?
    @Parameter(title: "Abrir Reloj") var clock: SystemShortcut?
    @Parameter(title: "Abrir Calendario") var calendar: SystemShortcut?
    @Parameter(title: "Abrir próximo evento") var event: SystemShortcut?
    @Parameter(title: "Abrir Clima") var weather: SystemShortcut?
    static var parameterSummary: some ParameterSummary {
        When(\.$simplified, .equalTo, true) {
            Summary {
                \.$plumpy
                \.$layout
                \.$simplified
                \.$showHello
                \.$japanese
                \.$pastelWeather
                \.$outer
                \.$inner
                \.$home
                \.$clock
                \.$calendar
                \.$event
                \.$weather
            }
        } otherwise: {
            Summary {
                \.$plumpy
                \.$layout
                \.$showHello
                \.$japanese
                \.$pastelWeather
                \.$outer
                \.$inner
                \.$home
                \.$clock
                \.$calendar
                \.$event
                \.$weather
            }
        }
    }
}
#endif
private struct SmallInfoEntry: TimelineEntry {
    let date: Date
    let reading: WeatherReading
    let event: HelloEventReading
    let configuration: SmallInfoConfiguration
}
#if !GRIMOIRE_HOST
private struct SmallInfoProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SmallInfoEntry {
        SmallInfoEntry(date: .now, reading: .empty, event: .preview, configuration: SmallInfoConfiguration())
    }
    func snapshot(for configuration: SmallInfoConfiguration, in context: Context) async -> SmallInfoEntry {
        let now = Date()
        let event = context.isPreview ? HelloEventReading.preview : await HelloCalendarSource.shared.read(at: now)
        return SmallInfoEntry(date: now, reading: ForecastDisk.cached(at: now)?.reading(at: now) ?? .empty,
                              event: event, configuration: configuration)
    }
    func timeline(for configuration: SmallInfoConfiguration, in context: Context) async -> Timeline<SmallInfoEntry> {
        if !context.isPreview && WidgetInteraction.current(at: .now) == nil {
            await WeatherService.shared.refreshIfDue(at: .now)
        }
        let now = Date()
        let cache = ForecastDisk.cached(at: now)
        if !context.isPreview {
            ShortcutReceipt.confirmTimeline(at: now, weatherSource: cache?.source,
                weatherFetchedAt: cache?.fetchedAt, activity: nil)
        }
        let event = context.isPreview ? HelloEventReading.preview : await HelloCalendarSource.shared.read(at: now)
        let refresh = HelloEventPolicy.refresh(at: now, event: event, weather: ForecastDisk.nextRefresh(at: now, cache: cache))
        return Timeline(entries: [SmallInfoEntry(date: now, reading: cache?.reading(at: now) ?? .empty,
                                  event: event, configuration: configuration)], policy: .after(refresh))
    }
}
#endif

enum InfoTypography {
    static let fontAvailable: Bool = {
        guard let url = WidgetArtwork.bundle.url(forResource: "VolteRounded-Bold", withExtension: "ttf") else { return false }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return UIFont(name: "VolteRounded-Bold", size: 12) != nil
    }()
    static func font(_ size: CGFloat) -> Font {
        fontAvailable ? .custom("VolteRounded-Bold", size: size) : .system(size: size, weight: .bold, design: .rounded)
    }
}
@MainActor
private struct SmallInfoView: View {
    let entry: SmallInfoEntry
    let finish: InfoFinish
    private let locale = Locale(identifier: "es_AR")
    // New palette sampled from the supplied icon screenshot: outer border
    // RGB 45/44/50, central panel RGB 51/51/63. Preserve the old palette.
    private var outerColor: Color { config.plumpy ? Color(white: 0.78) : finish.outerColor }
    private var innerColor: Color { config.plumpy ? .white : finish.innerColor }
    private let japaneseColor = Color(red: 157/255, green: 204/255, blue: 173/255)
    private var config: SmallInfoConfiguration { entry.configuration }
    private var outer: Double { config.outer?.fraction ?? (config.plumpy ? 1 : finish.defaultOuter) }
    private var inner: Double { config.inner?.fraction ?? (config.plumpy ? 1 : finish.defaultInner) }
    private func date(_ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = locale; f.calendar = .autoupdatingCurrent; f.timeZone = .autoupdatingCurrent
        f.dateFormat = pattern
        return f.string(from: entry.date)
    }
    private var weatherText: String {
        guard entry.reading.current != nil else { return "Clima no disponible" }
        if config.usesSimplifiedLayout { return "\(GlassCondition.description(entry.reading.code)) · \(WeatherReading.degrees(entry.reading.current))C" }
        return "\(GlassCondition.description(entry.reading.code)), con \(WeatherReading.degrees(entry.reading.current))C"
    }
    @ViewBuilder private func image(_ name: String) -> some View {
        if let url = WidgetArtwork.bundle.url(forResource: name, withExtension: "png"),
           let img = UIImage(contentsOfFile: url.path) {
            Image(uiImage: img).renderingMode(.original).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFit()
        } else {
            // No imitation or wrong Plumpy asset; missing resources are caught by the release preflight.
            Color.clear
        }
    }
    @ViewBuilder private func tap<V: View>(_ shortcut: SystemShortcut?, label: String, @ViewBuilder content: () -> V) -> some View {
        Group {
            if let shortcut {
                #if GRIMOIRE_HOST
                content().contentShape(.interaction, Rectangle())
                #else
                Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                    content().contentShape(.interaction, Rectangle())
                }
                #endif
            } else {
                #if GRIMOIRE_HOST
                content().contentShape(.interaction, Rectangle())
                #else
                Button(intent: StayOnGlassSmall()) {
                    content().contentShape(.interaction, Rectangle())
                }
                #endif
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityHint(shortcut == nil ? "Elegí la acción en Editar widget" : "Abrir aplicación configurada")
    }
    // Distinct raster identities prevent stale dynamic tint and preserve Plumpy alpha.
    private func row(_ asset: String?, _ value: String, _ s: CGFloat) -> some View {
        HStack(spacing: 8*s) {
            Group {
                if let asset {
                    let glyph = image((config.pastelWeather ? "HelloGrimoire-" : "HelloWhite-") + asset)
                    if config.plumpy {
                        image("HelloGrimoire-" + asset).saturation(0).brightness(-0.24)
                    } else if config.pastelWeather {
                        glyph
                    } else {
                        // Tint the original white Plumpy raster; keep its source alpha untouched.
                        // Overlaying the untinted glyph here would turn its opaque pixels white again.
                        glyph.colorMultiply(Color(white: 0.56))
                    }
                }
                else { Color.clear }
            }
            .frame(width: 16*s, height: 16*s)
            .accessibilityHidden(true)
            Text(value)
                .font(InfoTypography.font((config.usesLargerClock ? 11.25 : 11.5)*s))
                .lineSpacing(config.usesLargerClock ? -0.35*s : 0)
                .tracking(config.usesLargerClock ? -0.04*s : 0)
                .offset(y: config.usesLargerClock ? 1.5*s : 0)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 190*s, height: 34*s, alignment: .leading)
    }
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)/240
            let side = 240*s
            ZStack(alignment: .topLeading) {
                if finish == .crystal && !config.plumpy {
                    WidgetSurfaceLayer(surface: .crystal, alpha: outer)
                }
                ContainerRelativeShape().fill(outerColor.opacity(outer))
                // The approved mockup uses a fixed inner panel, independent of content.
                RoundedRectangle(cornerRadius: 30*s, style: .continuous)
                    .fill(innerColor.opacity(config.usesSimplifiedLayout ? 0 : inner))
                    .frame(width: 224*s, height: 193*s)
                    .position(x: 120*s, y: 135.5*s)
                    .allowsHitTesting(false)
                tap(config.home, label: "Saludo") {
                    HStack(spacing: 4*s) {
                        if config.showHello {
                            image("Medium04-Info").colorMultiply(config.plumpy ? .black : .white).frame(width: InfoHeaderLayout.helloWidth*s, height: InfoHeaderLayout.helloHeight*s)
                        }
                        if config.japanese {
                            Text(config.showHello ? "- こんにちは" : "こんにちは")
                                .font(.system(size: 12*s, weight: .bold, design: .rounded))
                                .foregroundStyle(config.plumpy ? .black : japaneseColor).lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(width: InfoHeaderLayout.titleWidth*s, height: InfoHeaderLayout.titleHeight*s, alignment: .leading)
                }
                .position(x: InfoHeaderLayout.titleCenterX*s, y: InfoHeaderLayout.centerY*s)
                .opacity(config.showHello || config.japanese ? 1 : 0)
                .allowsHitTesting(config.showHello || config.japanese)
                .accessibilityHidden(!config.showHello && !config.japanese)
                tap(config.clock, label: "Abrir Reloj") {
                    Text(.currentDate, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(locale))
                        .font(InfoTypography.font((config.usesLargerClock ? 25.5 : 23)*s))
                        .monospacedDigit().lineLimit(1)
                        .frame(width: 190*s, height: 32*s, alignment: .leading)
                }
                .position(x: 130*s, y: 72*s)
                tap(config.calendar, label: "Abrir Calendario") {
                    row("SmallInfoCalendar", config.usesSimplifiedLayout ? date("EEEE d MMMM") : "Hoy es " + date("EEEE d") + "\n" + date("'de' MMMM"), s)
                }
                .position(x: 120*s, y: 116*s)
                // A previously configured battery action must not open the wrong app.
                tap(config.event ?? config.calendar, label: "Abrir próximo evento") {
                    row(entry.event.asset, entry.event.text(at: entry.date), s)
                        .privacySensitive()
                }
                .position(x: 120*s, y: 159*s)
                tap(config.weather, label: "Abrir Clima") {
                    let glyph = AlbumWeatherGlyph.asset(condition: entry.reading.appleCondition,
                                                       code: entry.reading.code, day: entry.reading.isDay)
                    row(glyph.map { "AlbumWeather-" + $0 }, weatherText, s)
                }
                .position(x: 120*s, y: 202*s)
            }
            .frame(width: side, height: side)
            .foregroundStyle(config.plumpy ? Color.black : Color.white)
            .clipShape(ContainerRelativeShape())
            .frame(width: g.size.width, height: g.size.height)
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}
#if !GRIMOIRE_HOST
private struct SmallInfoColorWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetSmallInfoColor", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .color)
        }
        .configurationDisplayName("Hello")
        .description("Hora, fecha, próximo evento y clima; saludo configurable.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct SmallInfoGlassWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetSmallInfoGlass", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .liquid)
        }
        .configurationDisplayName("Hello Glass")
        .description("Hora, fecha, próximo evento y clima; saludo configurable.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct SmallInfoCrystalWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetSmallInfoCrystal", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .crystal)
        }
        .configurationDisplayName("Hello Crystal")
        .description("Hora, fecha, próximo evento y clima; saludo configurable.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct SmallInfoPastelWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetSmallInfoPastel", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .pastel)
        }
        .configurationDisplayName("Hello Pastel")
        .description("Nueva paleta basada en la referencia de iconos.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}
struct SmallInfoBundle: WidgetBundle {
    var body: some Widget {
        SmallInfoColorWidget()
        SmallInfoPastelWidget()
        SmallInfoGlassWidget()
        SmallInfoCrystalWidget()
    }
}

#endif

#if GRIMOIRE_HOST
@MainActor enum HelloWidgetPreview {
    static func render(_ kind: WidgetPreviewKind) -> some View {
        let config = SmallInfoConfiguration()
        return SmallInfoView(entry: SmallInfoEntry(date: WidgetPreviewSample.now,
            reading: WidgetPreviewSample.weather, event: .preview, configuration: config),
            finish: kind == .helloPastel ? .pastel : kind == .helloGlass ? .liquid : kind == .helloCrystal ? .crystal : .color)
    }
}
#endif
