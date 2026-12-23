import SwiftUI
import WidgetKit
import AppIntents
import UIKit
import CoreText
import CoreImage

enum CalendarYearLanguage: String, AppEnum {
    case spanish, bilingual, japanese
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Idioma del mes"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .spanish: "Español", .bilingual: "Español y japonés", .japanese: "Japonés"
    ]
}
enum CalendarYearTodayColor: String, AppEnum {
    case green, red, blue, graphite
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Color del día actual"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .green: "Verde pastel", .red: "Rojo pastel", .blue: "Azul pastel", .graphite: "Gris oscuro Plumpy"
    ]
    var fill: Color {
        switch self {
        case .graphite: return Color(white: 0.30)
        case .green: return Color(red: 108/255, green: 175/255, blue: 134/255)
        case .red: return Color(red: 213/255, green: 129/255, blue: 136/255)
        case .blue: return Color(red: 114/255, green: 169/255, blue: 214/255)
        }
    }
    var light: Color {
        switch self {
        case .graphite: return Color(white: 0.62)
        case .green: return Color(red: 167/255, green: 204/255, blue: 181/255)
        case .red: return Color(red: 227/255, green: 176/255, blue: 180/255)
        case .blue: return Color(red: 169/255, green: 203/255, blue: 229/255)
        }
    }
}
enum CalendarYearLayout: String, AppEnum {
    case normal, simplified, eventsLower
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Distribución"
    static var caseDisplayRepresentations: [CalendarYearLayout: DisplayRepresentation] = [
        .normal: "Normal",
        .simplified: "Simplificado",
        .eventsLower: "Eventos más abajo"
    ]
}
#if GRIMOIRE_HOST
struct CalendarYearConfiguration {
    var plumpy = false
    // Preserve the previous setting for widgets saved before the layout selector.
    var simplified = false
    var layout: CalendarYearLayout = .normal
    var usesSimplifiedLayout: Bool { (layout ?? (simplified ? .simplified : .normal)) == .simplified }
    var usesLowerEventsLayout: Bool { layout == .eventsLower }
    var volteMonth = false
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
    @Parameter(title: "Paleta Plumpy", default: false) var plumpy: Bool
    // Keep the legacy Bool for decoding existing widget configurations.
    @Parameter(title: "Compatibilidad: diseño simplificado anterior", default: false) var simplified: Bool
    @Parameter(title: "Distribución", default: .normal) var layout: CalendarYearLayout
    var usesSimplifiedLayout: Bool { layout == .simplified || (layout == .normal && simplified) }
    var usesLowerEventsLayout: Bool { layout == .eventsLower }
    @Parameter(title: "Usar Volte para el mes", default: false) var volteMonth: Bool
    @Parameter(title: "Idioma del mes", default: .spanish) var language: CalendarYearLanguage
    @Parameter(title: "Color del día actual", default: .green) var todayColor: CalendarYearTodayColor
    @Parameter(title: "Todos los iconos en colores Grimoire", default: true) var pastelIcons: Bool
    @Parameter(title: "Opacidad exterior (automática si vacía)") var outer: AlbumOpacity?
    @Parameter(title: "Opacidad interior (automática si vacía)") var inner: AlbumOpacity?
    @Parameter(title: "Abrir Calendario") var calendar: SystemShortcut?
    @Parameter(title: "Abrir próximo evento") var event: SystemShortcut?
    @Parameter(title: "Acción progreso del año") var progress: SystemShortcut?
    static var parameterSummary: some ParameterSummary {
        When(\.$simplified, .equalTo, true) {
            Summary {
                \.$plumpy
                \.$layout
                \.$simplified
                \.$volteMonth
                \.$language
                \.$todayColor
                \.$pastelIcons
                \.$outer
                \.$inner
                \.$calendar
                \.$event
                \.$progress
            }
        } otherwise: {
            Summary {
                \.$plumpy
                \.$layout
                \.$volteMonth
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
    private var ink: Color { config.plumpy ? .black : .white }
    private let green = Color(red: 157/255, green: 204/255, blue: 173/255)
    private let violet = Color(red: 190/255, green: 166/255, blue: 238/255)
    // All coordinates are in the same 240-point design space. The header band
    // ends at the unchanged inner surface's upper edge (y = 39).
    private enum Layout {
        static let side: CGFloat = 240
        static let center: CGFloat = 120
        static let headerY: CGFloat = 19.5
        static let textInset = InfoHeaderLayout.leading
        static let progressInset: CGFloat = 34
        static let contentWidth: CGFloat = 186
        static let monthInkHeight: CGFloat = 17.0
        static let monthCanvasHeight: CGFloat = 30
        // Thin the joined month silhouette without changing the original font.
        static let monthInkErosion: CGFloat = 0.50
        static let monthInkOpacity: CGFloat = 0.85
        static let progressInkHeight: CGFloat = 13
        static let progressInkWidth: CGFloat = 180
        static let calendarIconX = InfoHeaderLayout.calendarIconCenterX
        static let calendarIconY = InfoHeaderLayout.calendarIconCenterY
        static let iconX: CGFloat = 205
        static let footerY: CGFloat = 207
        static let starsWidth: CGFloat = 199
        static let eventWidth: CGFloat = 202
        static let eventHeight: CGFloat = 46
        // Balance visible text and card, not the grid's invisible frame.
        // Reserve the event markers below the last row as part of the intervening space.
        static let innerTop: CGFloat = 39
        static let innerHeight: CGFloat = 193
        static let gridInkAboveCenter: CGFloat = 42
        static let gridInkBelowCenter: CGFloat = 34
        static let verticalGap = (innerHeight - gridInkAboveCenter - gridInkBelowCenter - eventHeight) / 3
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
        plumpyImage(asset).opacity(name == "CalendarYearCalendar" ? 0.75 : 1)
    }
    @ViewBuilder private func plumpyImage(_ asset: String) -> some View {
        if let url = WidgetArtwork.bundle.url(forResource: asset, withExtension: "png"),
           let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).renderingMode(.original).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFit()
                .saturation(config.plumpy ? 0 : 1).brightness(config.plumpy ? -0.35 : 0)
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
    private struct NavigationPressStyle: ButtonStyle {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.66 : 1)
                .opacity(configuration.isPressed ? 0.28 : 1)
                .animation(reduceMotion ? nil : .easeOut(duration: configuration.isPressed ? 0.04 : 0.16), value: configuration.isPressed)
        }
    }
    @ViewBuilder private func pageButton(_ showProgress: Bool, icon: String, size: CGFloat) -> some View {
        #if GRIMOIRE_HOST
        originalIcon(icon).frame(width: size, height: size)
        #else
        Button(intent: CalendarYearSwitchIntent(key: CalendarYearNavigation.key(variant, config), showProgress: showProgress)) {
            originalIcon(icon).frame(width: size, height: size)
                .invalidatableContent()
                .frame(width: size * 1.45, height: size * 1.45)
                .contentShape(Rectangle())
        }.buttonStyle(NavigationPressStyle())
            .accessibilityLabel(showProgress ? "Mostrar progreso del año" : "Volver al calendario")
        #endif
    }
    private static let headingImageContext = CIContext(options: [.cacheIntermediates: false])

    // Render the exact Macintosh font with measured glyph bounds. The ink itself
    // is centered vertically, with a hard maximum width and height.
    private func inkHeading(_ text: String, width: CGFloat, height: CGFloat, s: CGFloat, japanese: Bool = false, matchHello: Bool = false) -> some View {
        let useVolte = (matchHello || japanese) && config.volteMonth && InfoTypography.fontAvailable
        let name = useVolte ? "VolteRounded-Bold" : (CalendarYearHeading.postScriptName ?? "HelveticaNeue-Bold")
        let font = CTFontCreateWithName(name as CFString, 100, nil)
        let attributes = NSMutableAttributedString(
            string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font,
                                       NSAttributedString.Key(kCTForegroundColorAttributeName as String): (config.plumpy ? UIColor.black : japanese ? UIColor(red: 157/255, green: 204/255, blue: 173/255, alpha: 1) : UIColor.white).cgColor]
        )
        if japanese {
            // The bundled Macintosh face includes digits, but not U+6708.
            // Use a handwritten CJK face for that single character when available.
            let range = (text as NSString).range(of: "月")
            if range.location != NSNotFound {
                let fallbackName = ["HannotateSC-W5", "HannotateTC-W5", "HiraginoSans-W4"]
                    .first { UIFont(name: $0, size: 100) != nil } ?? "HiraginoSans-W4"
                let fallback = CTFontCreateWithName(fallbackName as CFString, 88, nil)
                attributes.addAttribute(NSAttributedString.Key(kCTFontAttributeName as String), value: fallback, range: range)
            }
        }
        let line = CTLineCreateWithAttributedString(attributes as CFAttributedString)
        let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        let valid = !ink.isNull && !ink.isEmpty && ink.width.isFinite && ink.height.isFinite
        // A single font scale and baseline for every Latin month; no word-length fitting.
        let reference = CTLineCreateWithAttributedString(NSAttributedString(string: "diciembre", attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]) as CFAttributedString)
        let referenceInk = CTLineGetBoundsWithOptions(reference, .useGlyphPathBounds)
        let fixedScale = referenceInk.height > 0 ? Layout.monthInkHeight*s/referenceInk.height : 0
        let scale = valid ? (matchHello ? fixedScale : min(width*s/ink.width, height*s/ink.height)) : 0
        // Use a common vertical glyph envelope, including the tallest ascender
        // and deepest descender, so the same baseline never clips a month.
        let monthEnvelope = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"].reduce(referenceInk) { bounds, month in
            let sample = CTLineCreateWithAttributedString(NSAttributedString(string: month, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]) as CFAttributedString)
            return bounds.union(CTLineGetBoundsWithOptions(sample, .useGlyphPathBounds))
        }
        // Anchor diciembre to the visual center of Hello, preserving one baseline
        // for all months and reserving enough room for ascenders and descenders.
        let envelopeRadius = max(referenceInk.midY - monthEnvelope.minY, monthEnvelope.maxY - referenceInk.midY)
        let monthCanvasHeight = max(Layout.monthCanvasHeight*s, 2*envelopeRadius*fixedScale + 2*s)
        let drawingSize = CGSize(width: valid ? ink.width*scale : 0, height: matchHello ? monthCanvasHeight : height*s)
        func drawLine(_ cg: CGContext, height: CGFloat) {
            cg.saveGState()
            cg.translateBy(x: -ink.minX*scale, y: height/2 + (matchHello ? referenceInk.midY : ink.midY)*scale)
            cg.scaleBy(x: scale, y: -scale)
            cg.textMatrix = .identity
            cg.textPosition = .zero
            CTLineDraw(line, cg)
            cg.restoreGState()
        }
        // Supersample the full line so its joined strokes remain smooth.
        // Core Image's minimum filter reduces the silhouette, rather than
        // applying a separate outline to each glyph.
        let thinned: UIImage? = {
            guard matchHello, !useVolte, valid, scale > 0, s > 0, drawingSize.width > 0 else { return nil }
            let format = UIGraphicsImageRendererFormat()
            format.opaque = false
            format.scale = 8 / s
            let original = UIGraphicsImageRenderer(size: drawingSize, format: format).image { renderer in
                drawLine(renderer.cgContext, height: drawingSize.height)
            }
            guard let bitmap = original.cgImage,
                  let filter = CIFilter(name: "CIMorphologyMinimum") else { return nil }
            let input = CIImage(cgImage: bitmap)
            filter.setValue(input, forKey: kCIInputImageKey)
            filter.setValue(Layout.monthInkErosion * s * format.scale, forKey: kCIInputRadiusKey)
            guard let output = filter.outputImage,
                  let result = Self.headingImageContext.createCGImage(output, from: input.extent) else { return nil }
            return UIImage(cgImage: result, scale: format.scale, orientation: .up)
        }()
        return Canvas { context, canvas in
            guard valid, scale > 0 else { return }
            if let thinned {
                context.draw(Image(uiImage: thinned).renderingMode(.original), in: CGRect(origin: .zero, size: canvas))
            } else {
                context.withCGContext { cg in drawLine(cg, height: canvas.height) }
            }
        }
        .frame(width: drawingSize.width, height: drawingSize.height)
        // Match the visible median brightness of the original textured Hello artwork.
        .opacity(matchHello ? Double(Layout.monthInkOpacity) : (japanese ? 1 : 0.92))
        .accessibilityLabel(Text(verbatim: text))
    }
    private func monthHeading(_ s: CGFloat) -> some View {
        let month = format(entry.date, "MMMM").lowercased()
        return HStack(spacing: 4*s) {
            if config.language != .japanese {
                inkHeading(month, width: 0, height: Layout.monthInkHeight, s: s, matchHello: true)
                    .fixedSize(horizontal: true, vertical: true)
            }
            if config.language != .spanish {
                inkHeading((config.language == .bilingual ? "- " : "") + "\(policy.month)月",
                           width: config.language == .japanese ? 82.5 : 61,
                           height: config.language == .japanese ? 15 : 11,
                           s: s, japanese: true)
            }
            Spacer(minLength: 0)
        }.frame(width: 160*s, height: 39*s, alignment: .leading)
    }
    private func calendarGrid(_ s: CGFloat) -> some View {
        VStack(spacing: 5*s) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    Text(["L","M","M","J","V","S","D"][index])
                        .font(InfoTypography.font(12*s)).foregroundStyle(ink.opacity(0.62))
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
                                .font(InfoTypography.font((config.usesSimplifiedLayout ? 13 : 16)*s))
                                .foregroundStyle((current ? Color.white : ink).opacity(past ? 0.40 : 1))
                                .frame(width: (config.usesSimplifiedLayout ? 22 : 25)*s, height: 25*s)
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
                            Circle().fill(config.plumpy ? .gray : violet).frame(width: 4.2*s, height: 4.2*s)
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
            RoundedRectangle(cornerRadius: 2.5*s).fill(config.plumpy ? .gray : green).frame(width: 4*s, height: 30*s)
            VStack(alignment: .leading, spacing: 3*s) {
                Text("Próximo evento").font(InfoTypography.font(10*s)).foregroundStyle(ink.opacity(0.66))
                Text(eventTitle).font(InfoTypography.font(13*s)).lineLimit(1).minimumScaleFactor(0.68)
            }
            Spacer(minLength: 3*s)
            if !eventTime.isEmpty {
                Text(eventTime).font(InfoTypography.font(11.5*s)).foregroundStyle(ink.opacity(0.72)).lineLimit(1)
            }
        }.padding(.horizontal, 10*s)
            .frame(width: Layout.eventWidth*s, height: Layout.eventHeight*s)
            .background {
                RoundedRectangle(cornerRadius: 14*s, style: .continuous)
                    .fill(ink.opacity(finish == .pastel ? 0.055 : 0.10))
            }
            .privacySensitive()
    }
    private func calendarPage(_ s: CGFloat) -> some View {
        // The new layout adds a small amount to both gaps: the calendar moves down
        // slightly and the upcoming-event card moves down twice that amount.
        let gap = Layout.verticalGap + (config.usesLowerEventsLayout ? 4 : 0)
        let calendarY = Layout.innerTop + gap + Layout.gridInkAboveCenter
        let eventY = calendarY + Layout.gridInkBelowCenter + gap + Layout.eventHeight / 2
        return ZStack(alignment: .topLeading) {
            monthHeading(s).position(x: (Layout.textInset + 80)*s, y: InfoHeaderLayout.centerY*s)
            pageButton(true, icon: "CalendarYearCalendar", size: InfoHeaderLayout.calendarIconSize*s)
                .position(x: Layout.calendarIconX*s, y: Layout.calendarIconY*s)
            action(config.calendar, label: "Abrir Calendario") { calendarGrid(s) }
                .position(x: Layout.center*s, y: calendarY*s)
            action(config.event, label: "Abrir próximo evento") { eventCard(s) }
                .position(x: Layout.center*s, y: eventY*s)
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
        return ZStack(alignment: .topLeading) {
            action(config.progress, label: "Acción progreso del año") {
                ZStack(alignment: .topLeading) {
                    inkHeading(heading, width: Layout.progressInkWidth, height: Layout.progressInkHeight, s: s)
                        .frame(width: Layout.contentWidth*s, height: 39*s, alignment: .leading)
                        .position(x: Layout.center*s, y: Layout.headerY*s)
                    HStack(alignment: .firstTextBaseline, spacing: 2*s) {
                        Text(percentage).font(InfoTypography.font(25*s))
                        Text("%").font(InfoTypography.font(15*s)).foregroundStyle(config.plumpy ? .gray : green)
                    }
                    .frame(width: 160*s, height: 32*s, alignment: .leading)
                    .position(x: (Layout.progressInset + 80)*s, y: 62*s)
                    VStack(spacing: 6*s) {
                        ForEach(0..<3, id: \.self) { row in
                            HStack(spacing: 0) {
                                ForEach(0..<4, id: \.self) { column in
                                    star(row*4+column+1, 25*s)
                                        .frame(width: Layout.starsWidth/4*s, height: 29*s)
                                }
                            }
                        }
                    }.frame(width: Layout.starsWidth*s)
                        .position(x: Layout.center*s, y: 135*s)
                }.frame(width: Layout.side*s, height: 190*s)
            }.position(x: Layout.center*s, y: 95*s)
            Text(policy.remaining == 1 ? "1 día restante" : "\(policy.remaining) días restantes")
                .font(InfoTypography.font(11*s)).foregroundStyle(ink.opacity(0.72))
                .frame(width: 160*s, height: 19*s, alignment: .leading)
                .position(x: (Layout.progressInset + 80)*s, y: Layout.footerY*s)
            pageButton(false, icon: "CalendarYearBack", size: 21*s)
                .position(x: Layout.iconX*s, y: Layout.footerY*s)
        }.frame(width: Layout.side*s, height: Layout.side*s)
    }
    @ViewBuilder private func pageContent(_ s: CGFloat) -> some View {
        if entry.progress { progressPage(s) }
        else { calendarPage(s) }
    }
    var body: some View {
        GeometryReader { geometry in
            let s = min(geometry.size.width, geometry.size.height) / 240
            ZStack {
                if finish == .crystal && !config.plumpy { WidgetSurfaceLayer(surface: .crystal, alpha: outer) }
                ContainerRelativeShape().fill(config.plumpy ? Color(white: 0.78).opacity(config.outer?.fraction ?? 1) : finish.outerColor.opacity(outer))
                RoundedRectangle(cornerRadius: 30*s, style: .continuous)
                    .fill(config.plumpy ? Color.white.opacity(config.inner?.fraction ?? 1) : finish.innerColor.opacity(inner))
                    .frame(width: 224*s, height: 193*s)
                    .position(x: 120*s, y: 135.5*s)
                    .allowsHitTesting(false)
                ZStack {
                    pageContent(s)
                        .id(entry.progress)
                        .transition(AnyTransition.asymmetric(
                            insertion: .offset(x: 0, y: 8*s).combined(with: .opacity),
                            removal: .offset(x: 0, y: -8*s).combined(with: .opacity)
                        ))
                }
                .frame(width: Layout.side*s, height: Layout.side*s)
                .clipped()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: entry.progress)
            }
            .frame(width: 240*s, height: 240*s)
            .foregroundStyle(config.plumpy ? Color.black : Color.white)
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
