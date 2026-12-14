import SwiftUI
import WidgetKit
import AppIntents
import UIKit
import CoreText

enum CalendarYearLanguage: String, AppEnum {
    case spanish, bilingual, japanese
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Idioma del mes"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .spanish: "Español", .bilingual: "Español y japonés", .japanese: "Japonés"
    ]
}
enum CalendarYearTodayColor: String, AppEnum {
    case green, red, blue
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Color del día actual"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .green: "Verde pastel", .red: "Rojo pastel", .blue: "Azul pastel"
    ]
    var fill: Color {
        switch self {
        case .green: return Color(red: 108/255, green: 175/255, blue: 134/255)
        case .red: return Color(red: 213/255, green: 129/255, blue: 136/255)
        case .blue: return Color(red: 114/255, green: 169/255, blue: 214/255)
        }
    }
    var light: Color {
        switch self {
        case .green: return Color(red: 167/255, green: 204/255, blue: 181/255)
        case .red: return Color(red: 227/255, green: 176/255, blue: 180/255)
        case .blue: return Color(red: 169/255, green: 203/255, blue: 229/255)
        }
    }
}
#if GRIMOIRE_HOST
struct CalendarYearConfiguration {
    var language: CalendarYearLanguage = .spanish
    var todayColor: CalendarYearTodayColor = .green
    var pastelIcons = true
    var outer: AlbumOpacity? = nil
    var inner: AlbumOpacity? = nil
    var calendar: SystemShortcut? = nil
    var event: SystemShortcut? = nil
    var progress: SystemShortcut? = nil
}
#else
struct CalendarYearConfiguration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Calendario y progreso anual"
    @Parameter(title: "Idioma del mes", default: .spanish) var language: CalendarYearLanguage
    @Parameter(title: "Color del día actual", default: .green) var todayColor: CalendarYearTodayColor
    @Parameter(title: "Todos los iconos en colores Grimoire", default: true) var pastelIcons: Bool
    @Parameter(title: "Opacidad exterior (automática si vacía)") var outer: AlbumOpacity?
    @Parameter(title: "Opacidad interior (automática si vacía)") var inner: AlbumOpacity?
    @Parameter(title: "Abrir Calendario") var calendar: SystemShortcut?
    @Parameter(title: "Abrir próximo evento") var event: SystemShortcut?
    @Parameter(title: "Acción progreso del año") var progress: SystemShortcut?
    static var parameterSummary: some ParameterSummary {
        Summary {
            \.$language
            \.$todayColor
            \.$pastelIcons
            \.$outer
            \.$inner
            \.$calendar
            \.$event
            \.$progress
        }
    }
}
#endif

private enum CalendarYearVariant: String {
    case color = "GrimoireWidgetCalendarYearColor"
    case pastel = "GrimoireWidgetCalendarYearPastel"
    case glass = "GrimoireWidgetCalendarYearGlass"
    case crystal = "GrimoireWidgetCalendarYearCrystal"
    var finish: InfoFinish {
        switch self { case .color: return .color; case .pastel: return .pastel; case .glass: return .liquid; case .crystal: return .crystal }
    }
}
private struct CalendarYearEntry: TimelineEntry {
    let date: Date
    let configuration: CalendarYearConfiguration
    let reading: CalendarYearReading
    let progress: Bool
}

#if !GRIMOIRE_HOST
private enum CalendarYearNavigation {
    // The same extension-local navigation route as the existing multipage widgets.
    // Separate each material and distinct configuration; identical instances share state.
    static func key(_ variant: CalendarYearVariant, _ configuration: CalendarYearConfiguration) -> String {
        "grimoire.widgets.calendar-year." + variant.rawValue + "." + configuration.language.rawValue + "." + configuration.todayColor.rawValue
    }
    static func progress(_ key: String) -> Bool { UserDefaults.standard.bool(forKey: key) }
    static func recent(_ key: String, at now: Date) -> Bool {
        let age = now.timeIntervalSince1970 - UserDefaults.standard.double(forKey: key + ".tap")
        return (0...6).contains(age)
    }
    static func select(_ progress: Bool, _ key: String) {
        UserDefaults.standard.set(progress, forKey: key)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: key + ".tap")
        WidgetInteraction.mark()
    }
}
struct CalendarYearSwitchIntent: AppIntent {
    static var title: LocalizedStringResource = "Cambiar pantalla del calendario Grimoire"
    static var openAppWhenRun = false
    static var allowedExecutionTargets: IntentExecutionTargets { .widgetKitExtension }
    @Parameter(title: "Configuración") var navigationKey: String
    @Parameter(title: "Mostrar progreso") var showProgress: Bool
    init() {}
    fileprivate init(key: String, showProgress: Bool) {
        self.navigationKey = key
        self.showProgress = showProgress
    }
    func perform() async throws -> some IntentResult {
        guard navigationKey.hasPrefix("grimoire.widgets.calendar-year."), navigationKey.count < 160 else { return .result() }
        CalendarYearNavigation.select(showProgress, navigationKey)
        return .result()
    }
}
private struct CalendarYearProvider: AppIntentTimelineProvider {
    let variant: CalendarYearVariant
    func placeholder(in context: Context) -> CalendarYearEntry {
        .init(date: .now, configuration: .init(), reading: .empty, progress: false)
    }
    func snapshot(for configuration: CalendarYearConfiguration, in context: Context) async -> CalendarYearEntry {
        let now = Date()
        let reading = context.isPreview ? CalendarYearReading.empty : await HelloCalendarSource.shared.readCalendarYear(at: now, useCached: true)
        let key = CalendarYearNavigation.key(variant, configuration)
        return .init(date: now, configuration: configuration, reading: reading, progress: !context.isPreview && CalendarYearNavigation.progress(key))
    }
    func timeline(for configuration: CalendarYearConfiguration, in context: Context) async -> Timeline<CalendarYearEntry> {
        let now = Date()
        let key = CalendarYearNavigation.key(variant, configuration)
        let reading = context.isPreview ? CalendarYearReading.empty : await HelloCalendarSource.shared.readCalendarYear(at: now, useCached: CalendarYearNavigation.recent(key, at: now))
        let date = Date()
        let progress = !context.isPreview && CalendarYearNavigation.progress(key)
        let entry = CalendarYearEntry(date: date, configuration: configuration, reading: reading, progress: progress)
        return Timeline(entries: [entry], policy: .after(CalendarYearPolicy(at: date).refresh(now: date, event: reading.next)))
    }
}
#endif

private enum CalendarYearHeading {
    static let postScriptName: String? = {
        guard let url = WidgetArtwork.bundle.url(forResource: "CalendarYearHeader", withExtension: "otf") else { return nil }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let descriptor = descriptors.first,
              let name = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String,
              UIFont(name: name, size: 12) != nil else { return nil }
        return name
    }()
    static func font(_ size: CGFloat) -> Font {
        if let name = postScriptName { return .custom(name, size: size) }
        return InfoTypography.font(size)
    }
}

@MainActor private struct CalendarYearView: View {
    let entry: CalendarYearEntry
    let variant: CalendarYearVariant
    private var finish: InfoFinish { variant.finish }
    private var config: CalendarYearConfiguration { entry.configuration }
    private var policy: CalendarYearPolicy { CalendarYearPolicy(at: entry.date) }
    private let green = Color(red: 157/255, green: 204/255, blue: 173/255)
    private let violet = Color(red: 190/255, green: 166/255, blue: 238/255)
    // All coordinates are in the same 240-point design space. The header band
    // ends at the unchanged inner surface's upper edge (y = 39).
    private enum Layout {
        static let side: CGFloat = 240
        static let center: CGFloat = 120
        static let headerY: CGFloat = 19.5
        static let textInset: CGFloat = 27
        static let contentWidth: CGFloat = 186
        static let iconX: CGFloat = 205
        static let footerY: CGFloat = 207
        static let starsWidth: CGFloat = 199
        static let eventWidth: CGFloat = 202
        static let eventHeight: CGFloat = 46
        static let eventY: CGFloat = 199
        static let calendarY: CGFloat = 107
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var outer: Double { config.outer?.fraction ?? finish.defaultOuter }
    private var inner: Double { config.inner?.fraction ?? finish.defaultInner }
    private func format(_ date: Date, _ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_AR")
        f.calendar = policy.calendar
        f.timeZone = policy.calendar.timeZone
        f.dateFormat = pattern
        return f.string(from: date)
    }
    @ViewBuilder private func originalIcon(_ name: String) -> some View {
        let theme = config.pastelIcons ? "Grimoire" : "White"
        let asset = name == "CalendarYearCalendar" ? "Hello\(theme)-SmallInfoCalendar" : "CalendarYear\(theme)Back"
        plumpyImage(asset)
    }
    @ViewBuilder private func plumpyImage(_ asset: String) -> some View {
        if let url = WidgetArtwork.bundle.url(forResource: asset, withExtension: "png"),
           let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).renderingMode(.original).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFit()
        } else { Color.clear }
    }
    @ViewBuilder private func action<V: View>(_ shortcut: SystemShortcut?, label: String, @ViewBuilder content: () -> V) -> some View {
        #if GRIMOIRE_HOST
        content().contentShape(.interaction, Rectangle())
        #else
        if let shortcut {
            Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                content().contentShape(.interaction, Rectangle())
            }.buttonStyle(.plain).accessibilityLabel(label)
        } else {
            Button(intent: StayOnGlassSmall()) {
                content().contentShape(.interaction, Rectangle())
            }.buttonStyle(.plain).accessibilityLabel(label)
                .accessibilityHint("Elegí la acción en Editar widget")
        }
        #endif
    }
    @ViewBuilder private func pageButton(_ showProgress: Bool, icon: String, size: CGFloat) -> some View {
        #if GRIMOIRE_HOST
        originalIcon(icon).frame(width: size, height: size)
        #else
        Button(intent: CalendarYearSwitchIntent(key: CalendarYearNavigation.key(variant, config), showProgress: showProgress)) {
            originalIcon(icon).frame(width: size, height: size)
                .frame(width: size * 1.45, height: size * 1.45)
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityLabel(showProgress ? "Mostrar progreso del año" : "Volver al calendario")
        #endif
    }
    // Center the visible glyphs, not the nominal line box. Macintosh has
    // notably different ascenders/descenders for different month names.
    private func opticalY(_ text: String, font: UIFont?) -> CGFloat {
        guard let font else { return 0 }
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: text, attributes: [.font: font]) as CFAttributedString
        )
        let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        guard !ink.isNull, !ink.isEmpty else { return 0 }
        return ink.midY - (font.ascender + font.descender) / 2
    }
    private func monthHeading(_ s: CGFloat) -> some View {
        let month = format(entry.date, "MMMM").lowercased()
        let size = 26.35*s
        let face = CalendarYearHeading.postScriptName.flatMap { UIFont(name: $0, size: size) }
        return
        HStack(spacing: 4*s) {
            if config.language != .japanese {
                Text(month)
                    .font(CalendarYearHeading.font(size))
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .offset(y: opticalY(month, font: face))
            }
            if config.language != .spanish {
                Text((config.language == .bilingual ? "- " : "") + "\(policy.month)月")
                    .font(.system(size: (config.language == .japanese ? 23 : 13)*s, weight: .bold, design: .rounded))
                    .foregroundStyle(green)
                    .lineLimit(1).fixedSize(horizontal: true, vertical: false)
            }
            Spacer(minLength: 0)
        }.frame(width: 160*s, height: 39*s, alignment: .leading)
    }
    private func calendarGrid(_ s: CGFloat) -> some View {
        VStack(spacing: 5*s) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    Text(["L","M","M","J","V","S","D"][index])
                        .font(InfoTypography.font(12*s)).foregroundStyle(.white.opacity(0.62))
                        .frame(width: 28.5*s, height: 21*s)
                }
            }
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        let day = policy.days[row*7+column]
                        let current = policy.calendar.isDate(day, inSameDayAs: policy.today)
                        let past = day < policy.today
                        VStack(spacing: 1*s) {
                            Text("\(policy.calendar.component(.day, from: day))")
                                .font(InfoTypography.font(15.2*s))
                                .foregroundStyle(.white.opacity(past ? 0.40 : 1))
                                .frame(width: 25*s, height: 25*s)
                                .background {
                                    if current {
                                        RoundedRectangle(cornerRadius: 8*s, style: .continuous)
                                            .fill(config.todayColor.fill.opacity(0.83))
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 8*s, style: .continuous)
                                                    .strokeBorder(config.todayColor.light, lineWidth: 1.2*s)
                                            }
                                    }
                                }
                            Circle().fill(violet).frame(width: 4.2*s, height: 4.2*s)
                                .opacity(entry.reading.daysWithEvents.contains(day) ? (past ? 0.45 : 1) : 0)
                                .privacySensitive()
                        }
                        .frame(width: 28.5*s, height: 32*s)
                        .accessibilityLabel(format(day, "EEEE d MMMM"))
                    }
                }
            }
        }.frame(width: 203*s, height: 101*s)
    }
    private var eventTitle: String {
        switch entry.reading.next {
        case .event(let item): return item.title
        case .permission: return "Permití Calendario"
        case .unavailable: return "No disponible"
        case .empty: return "Sin eventos próximos"
        }
    }
    private var eventTime: String {
        guard case .event(let item) = entry.reading.next else { return "" }
        return item.allDay ? "Todo el día" : format(item.start, "HH:mm")
    }
    private func eventCard(_ s: CGFloat) -> some View {
        HStack(spacing: 8*s) {
            RoundedRectangle(cornerRadius: 2.5*s).fill(green).frame(width: 4*s, height: 30*s)
            VStack(alignment: .leading, spacing: 3*s) {
                Text("Próximo evento").font(InfoTypography.font(10*s)).foregroundStyle(.white.opacity(0.66))
                Text(eventTitle).font(InfoTypography.font(13*s)).lineLimit(1).minimumScaleFactor(0.68)
            }
            Spacer(minLength: 3*s)
            if !eventTime.isEmpty {
                Text(eventTime).font(InfoTypography.font(11.5*s)).foregroundStyle(.white.opacity(0.72)).lineLimit(1)
            }
        }.padding(.horizontal, 10*s)
            .frame(width: Layout.eventWidth*s, height: Layout.eventHeight*s)
            .background {
                RoundedRectangle(cornerRadius: 14*s, style: .continuous)
                    .fill(.white.opacity(finish == .pastel ? 0.055 : 0.10))
            }
            .privacySensitive()
    }
    private func calendarPage(_ s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            monthHeading(s).position(x: (Layout.textInset + 80)*s, y: Layout.headerY*s)
            pageButton(true, icon: "CalendarYearCalendar", size: 22*s)
                .position(x: Layout.iconX*s, y: Layout.headerY*s)
            action(config.calendar, label: "Abrir Calendario") { calendarGrid(s) }
                .position(x: Layout.center*s, y: Layout.calendarY*s)
            action(config.event, label: "Abrir próximo evento") { eventCard(s) }
                .position(x: Layout.center*s, y: Layout.eventY*s)
        }.frame(width: 240*s, height: 240*s)
    }
    private func star(_ month: Int, _ size: CGFloat) -> some View {
        let fill = policy.fraction(month: month)
        let asset = config.pastelIcons ? "CalendarYearGrimoireStar" : "CalendarYearWhiteStar"
        // Exact owner PNG bounds: x=6...89 of 96; preserve the Plumpy 35% unelapsed layer.
        let extent = fill == 0 ? 0 : fill == 1 ? 1 : 0.0625 + 0.875*fill
        return ZStack(alignment: .leading) {
            plumpyImage(asset).frame(width: size, height: size)
                .opacity(89.0 / 255.0)
                .mask(alignment: .trailing) { Rectangle().frame(width: size * CGFloat(1 - extent)) }
            plumpyImage(asset).frame(width: size, height: size)
                .mask(alignment: .leading) { Rectangle().frame(width: size * CGFloat(extent)) }
        }.frame(width: size, height: size)
            .accessibilityLabel("Mes \(month), \(Int(fill * 100)) por ciento")
    }
    private var percentage: String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "es_AR")
        f.minimumFractionDigits = 1
        f.maximumFractionDigits = 1
        return f.string(from: NSNumber(value: policy.percent)) ?? "—"
    }
    private func progressPage(_ s: CGFloat) -> some View {
        let heading = String(policy.year) + " – Progreso del año"
        let headingSize = 16*s
        let headingFont = InfoTypography.fontAvailable ? UIFont(name: "VolteRounded-Bold", size: headingSize) : nil
        return ZStack(alignment: .topLeading) {
            action(config.progress, label: "Acción progreso del año") {
                ZStack(alignment: .topLeading) {
                    Text(verbatim: heading)
                        .font(InfoTypography.font(headingSize))
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .offset(y: opticalY(heading, font: headingFont))
                        .frame(width: Layout.contentWidth*s, height: 39*s, alignment: .leading)
                        .position(x: Layout.center*s, y: Layout.headerY*s)
                    HStack(alignment: .firstTextBaseline, spacing: 2*s) {
                        Text(percentage).font(InfoTypography.font(23*s))
                        Text("%").font(InfoTypography.font(14*s)).foregroundStyle(green)
                    }
                    .frame(width: Layout.contentWidth*s, height: 32*s, alignment: .leading)
                    .position(x: Layout.center*s, y: 62*s)
                    VStack(spacing: 6*s) {
                        ForEach(0..<3, id: \.self) { row in
                            HStack(spacing: 0) {
                                ForEach(0..<4, id: \.self) { column in
                                    star(row*4+column+1, 27*s)
                                        .frame(width: Layout.starsWidth/4*s, height: 29*s)
                                }
                            }
                        }
                    }.frame(width: Layout.starsWidth*s)
                        .position(x: Layout.center*s, y: 135*s)
                }.frame(width: Layout.side*s, height: 190*s)
            }.position(x: Layout.center*s, y: 95*s)
            Text(policy.remaining == 1 ? "1 día restante" : "\(policy.remaining) días restantes")
                .font(InfoTypography.font(11*s)).foregroundStyle(.white.opacity(0.72))
                .frame(width: 160*s, height: 19*s, alignment: .leading)
                .position(x: (Layout.textInset + 80)*s, y: Layout.footerY*s)
            pageButton(false, icon: "CalendarYearBack", size: 21*s)
                .position(x: Layout.iconX*s, y: Layout.footerY*s)
        }.frame(width: Layout.side*s, height: Layout.side*s)
    }
    var body: some View {
        GeometryReader { geometry in
            let s = min(geometry.size.width, geometry.size.height) / 240
            ZStack {
                if finish == .crystal { WidgetSurfaceLayer(surface: .crystal, alpha: outer) }
                ContainerRelativeShape().fill(finish.outerColor.opacity(outer))
                RoundedRectangle(cornerRadius: 30*s, style: .continuous)
                    .fill(finish.innerColor.opacity(inner))
                    .frame(width: 224*s, height: 193*s)
                    .position(x: 120*s, y: 135.5*s)
                    .allowsHitTesting(false)
                ZStack {
                    Group {
                        if entry.progress { progressPage(s) }
                        else { calendarPage(s) }
                    }.id(entry.progress).transition(.opacity)
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.15), value: entry.progress)
            }
            .frame(width: 240*s, height: 240*s)
            .foregroundStyle(.white)
            .clipShape(ContainerRelativeShape())
            .frame(width: geometry.size.width, height: geometry.size.height)
        }.containerBackground(for: .widget) { Color.clear }
    }
}
#if !GRIMOIRE_HOST
private struct CalendarYearColorWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetCalendarYearColor", intent: CalendarYearConfiguration.self, provider: CalendarYearProvider(variant: .color)) { entry in
            CalendarYearView(entry: entry, variant: .color)
        }
        .configurationDisplayName("Calendario")
        .description("Calendario de dos semanas, próximo evento y progreso anual.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct CalendarYearPastelWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetCalendarYearPastel", intent: CalendarYearConfiguration.self, provider: CalendarYearProvider(variant: .pastel)) { entry in
            CalendarYearView(entry: entry, variant: .pastel)
        }
        .configurationDisplayName("Calendario Pastel")
        .description("Calendario de dos semanas, próximo evento y progreso anual.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct CalendarYearGlassWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetCalendarYearGlass", intent: CalendarYearConfiguration.self, provider: CalendarYearProvider(variant: .glass)) { entry in
            CalendarYearView(entry: entry, variant: .glass)
        }
        .configurationDisplayName("Calendario Glass")
        .description("Calendario de dos semanas, próximo evento y progreso anual.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct CalendarYearCrystalWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "GrimoireWidgetCalendarYearCrystal", intent: CalendarYearConfiguration.self, provider: CalendarYearProvider(variant: .crystal)) { entry in
            CalendarYearView(entry: entry, variant: .crystal)
        }
        .configurationDisplayName("Calendario Crystal")
        .description("Calendario de dos semanas, próximo evento y progreso anual.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}
struct CalendarYearBundle: WidgetBundle {
    var body: some Widget {
        CalendarYearColorWidget()
        CalendarYearPastelWidget()
        CalendarYearGlassWidget()
        CalendarYearCrystalWidget()
    }
}
#endif

#if GRIMOIRE_HOST
@MainActor enum CalendarYearPreview {
    static func render(_ kind: WidgetPreviewKind, progress: Bool) -> some View {
        let variant: CalendarYearVariant = kind == .calendarYearPastel ? .pastel : kind == .calendarYearGlass ? .glass : kind == .calendarYearCrystal ? .crystal : .color
        let date = WidgetPreviewSample.now
        let policy = CalendarYearPolicy(at: date)
        let event = HelloCalendarEvent(title: "Cena", start: policy.calendar.date(byAdding: .day, value: 2, to: date) ?? date, allDay: false)
        return CalendarYearView(entry: .init(date: date, configuration: .init(), reading: policy.reading(events: [event], now: date), progress: progress), variant: variant)
    }
}
#endif
