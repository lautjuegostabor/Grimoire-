import SwiftUI
import UIKit
import WidgetKit

// Catalog entries mirror the registered WidgetKit kinds. Names are checked
// against all 22 actual declarations by the release preflight.
enum WidgetPreviewKind: String, CaseIterable, Identifiable {
    case classic = "GrimoireWidget"
    case classicClear = "GrimoireWidgetNative"
    case classicCrystal = "GrimoireWidgetCrystalSmall"
    case album = "GrimoireWidgetAlbum"
    case albumGlass = "GrimoireWidgetAlbumGlass"
    case albumGlassOval = "GrimoireWidgetAlbumGlassOval"
    case albumCrystal = "GrimoireWidgetAlbumCrystal"
    case albumCrystalOval = "GrimoireWidgetAlbumCrystalOval"
    case hello = "GrimoireWidgetSmallInfoColor"
    case helloPastel = "GrimoireWidgetSmallInfoPastel"
    case helloGlass = "GrimoireWidgetSmallInfoGlass"
    case helloCrystal = "GrimoireWidgetSmallInfoCrystal"
    case calendarYear = "GrimoireWidgetCalendarYearColor"
    case calendarYearPastel = "GrimoireWidgetCalendarYearPastel"
    case calendarYearGlass = "GrimoireWidgetCalendarYearGlass"
    case calendarYearCrystal = "GrimoireWidgetCalendarYearCrystal"
    case panorama = "GrimoireWidgetMedium"
    case panoramaClear = "GrimoireWidgetNativeMedium"
    case panoramaCrystal = "GrimoireWidgetCrystalMedium"
    case info = "GrimoireWidgetMedium04Clear"
    case infoGlass = "GrimoireWidgetMedium04Glass"
    case infoCrystal = "GrimoireWidgetMedium04Crystal"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .classic: return "Clásico"
        case .classicClear: return "Clásico Transparente"
        case .classicCrystal: return "Clásico Crystal"
        case .album: return "Álbum"
        case .albumGlass: return "Álbum Glass"
        case .albumGlassOval: return "Álbum Glass Oval"
        case .albumCrystal: return "Álbum Crystal"
        case .albumCrystalOval: return "Álbum Crystal Oval"
        case .hello: return "Hello"
        case .helloPastel: return "Hello Pastel"
        case .helloGlass: return "Hello Glass"
        case .helloCrystal: return "Hello Crystal"
        case .calendarYear: return "Calendario"
        case .calendarYearPastel: return "Calendario Pastel"
        case .calendarYearGlass: return "Calendario Glass"
        case .calendarYearCrystal: return "Calendario Crystal"
        case .panorama: return "Panorama"
        case .panoramaClear: return "Panorama Transparente"
        case .panoramaCrystal: return "Panorama Crystal"
        case .info: return "Info"
        case .infoGlass: return "Info Glass"
        case .infoCrystal: return "Info Crystal"
        }
    }
    var isMedium: Bool {
        switch self {
        case .panorama, .panoramaClear, .panoramaCrystal, .info, .infoGlass, .infoCrystal: return true
        default: return false
        }
    }
    var nativeMaterial: Bool {
        switch self {
        case .classic, .panorama, .helloGlass, .calendarYearGlass, .albumGlass, .albumGlassOval, .infoGlass: return true
        default: return false
        }
    }
    var crystal: Bool {
        switch self {
        case .classicCrystal, .panoramaCrystal, .helloCrystal, .calendarYearCrystal, .infoCrystal, .albumCrystal, .albumCrystalOval: return true
        default: return false
        }
    }
    var isCalendarYear: Bool { [.calendarYear, .calendarYearPastel, .calendarYearGlass, .calendarYearCrystal].contains(self) }
    var isTransparent: Bool {
        switch self {
        case .classicClear, .panoramaClear, .album, .info: return true
        default: return false
        }
    }
}

@MainActor enum WidgetPreviewSample {
    static let now = Date()
    static let weather = WeatherReading(current: 22, nextHour: 23, tomorrowHigh: 25,
                                       code: 2, isDay: true, fetchedAt: now)
    static let forecast = GlassForecast(current: weather, hours: (1...5).map {
        GlassHour(date: now.addingTimeInterval(Double($0)*3600), temperature: Double(22+$0), code: 1, day: true)
    })
    static let photo: UIImage? = {
        guard let url = Bundle.main.url(forResource: "header-grimoire", withExtension: "jpg") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()
}

@MainActor private struct WidgetCatalogPreview: View {
    let kind: WidgetPreviewKind
    var design: SmallDesign = .glass
    var page: Page = .home
    var activityPage: Small21Page = .calendar
    var yearProgress: Bool = false
    var body: some View {
        GeometryReader { geometry in
            let radius = min(geometry.size.width, geometry.size.height)*0.19
            ZStack {
                // Illustrative neutral backdrop for transparent/native
                // materials; the actual system descriptor is owned by iOS.
                LinearGradient(colors: [Color(red: 0.25, green: 0.31, blue: 0.37),
                                        Color(red: 0.12, green: 0.16, blue: 0.21)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                if kind.nativeMaterial {
                    RoundedRectangle(cornerRadius: radius)
                        .fill(.ultraThinMaterial)
                        .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(.white.opacity(0.17),lineWidth: 1) }
                }
                switch kind {
                case .hello, .helloPastel, .helloGlass, .helloCrystal:
                    HelloWidgetPreview.render(kind)
                case .calendarYear, .calendarYearPastel, .calendarYearGlass, .calendarYearCrystal:
                    CalendarYearPreview.render(kind, progress: yearProgress)
                case .info, .infoGlass, .infoCrystal:
                    InfoWidgetPreview.render(kind)
                default:
                    ClassicWidgetPreview.render(kind, design: design, page: page, activityPage: activityPage)
                }
            }
            .containerShape(RoundedRectangle(cornerRadius: radius))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(kind.isMedium ? 1480.0/708.0 : 1, contentMode: .fit)
        .environment(\.colorScheme, .dark)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private enum WidgetCatalogFamily: String, CaseIterable, Identifiable {
    case hello, calendarYear, classic, album, panorama, info
    var id: String { rawValue }
    var variants: [WidgetPreviewKind] {
        switch self {
        case .classic: return [.classic, .classicClear, .classicCrystal]
        case .album: return [.album, .albumGlass, .albumGlassOval, .albumCrystal, .albumCrystalOval]
        case .hello: return [.hello, .helloPastel, .helloGlass, .helloCrystal]
        case .calendarYear: return [.calendarYear, .calendarYearPastel, .calendarYearGlass, .calendarYearCrystal]
        case .panorama: return [.panorama, .panoramaClear, .panoramaCrystal]
        case .info: return [.info, .infoGlass, .infoCrystal]
        }
    }
    var designCount: Int { self == .classic ? variants.count * 4 : variants.count }
    var representative: WidgetPreviewKind { variants[0] }
    var name: String { representative.name }
    var isMedium: Bool { representative.isMedium }
}

@MainActor struct GrimoireWidgetsPage: View {
    @Environment(\.colorScheme) private var scheme
    private var background: Color { Color(white: scheme == .dark ? 0.07 : 0.96) }
    private var editorialInk: Color { scheme == .dark ? .white : Color(white: 0.07) }
    private var editorialBackground: Color { .clear }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Widgets.").font(.system(size: 35, weight: .bold)).accessibilityAddTraits(.isHeader)
                editorial("Tus widgets.", subtitle: "COLECCIÓN DE DISEÑOS", headerCard: true) { width, height in
                    if let url = Bundle.main.url(forResource: "header-widgets", withExtension: "jpg"),
                       let photo = UIImage(contentsOfFile: url.path) {
                        let scale = max(width / photo.size.width, height / photo.size.height)
                        let imageHeight = photo.size.height * scale
                        Image(uiImage: photo).resizable().interpolation(.high)
                            .frame(width: photo.size.width * scale, height: imageHeight)
                            .offset(y: -max(0, imageHeight - height) * 0.25)
                            .frame(width: width, height: height).clipped()
                    } else { Color.clear }
                }
                familySection("Small", medium: false)
                familySection("Medium", medium: true)
                Text("Vistas ilustrativas con datos de ejemplo. Los materiales de cristal se adaptan a iOS y al fondo de pantalla.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
    }
    private func editorial<Artwork: View>(_ title: String, subtitle: String,
                            count: Int? = nil, headerCard: Bool = false, @ViewBuilder artwork: @escaping (CGFloat, CGFloat) -> Artwork) -> some View {
        let cardInk = headerCard ? (scheme == .dark ? Color(white: 0.07) : .white) : editorialInk
        let cardBackground = headerCard ? (scheme == .dark ? Color(white: 0.90) : Color(white: 0.08)) : editorialBackground
        return GeometryReader { geometry in
            let width = geometry.size.width * 0.51
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 9) {
                    Text(subtitle).font(.system(size: 10, weight: .semibold)).tracking(1.2)
                        .foregroundStyle(cardInk.opacity(0.72))
                    Text(title).font(.system(size: 23, weight: .bold)).foregroundStyle(cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                    if let count { Text("\(count) variantes").font(.caption).foregroundStyle(cardInk.opacity(0.72)) }
                    Spacer(minLength: 0)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
                artwork(width, geometry.size.height)
                    .frame(width: width, height: geometry.size.height).clipped()
                    .accessibilityHidden(true)
            }.background(cardBackground).clipShape(RoundedRectangle(cornerRadius: 21))
        }.frame(height: 188)
    }
    private func familySection(_ title: String, medium: Bool) -> some View {
        let families = WidgetCatalogFamily.allCases.filter { $0.isMedium == medium }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text(String(format: "%02d familias", families.count)).font(.caption).foregroundStyle(.secondary)
            }
            GeometryReader { geometry in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(families) { family in
                            NavigationLink {
                                variantsPage(family)
                            } label: {
                                editorial(family.name + ".", subtitle: medium ? "COLECCIÓN MEDIUM" : "COLECCIÓN SMALL",
                                          count: family.designCount) { width, height in
                                    WidgetCatalogPreview(kind: family.representative)
                                        .frame(width: width, height: height)
                                }.frame(width: geometry.size.width)
                            }.buttonStyle(.plain)
                        }
                    }.scrollTargetLayout()
                }.scrollTargetBehavior(.viewAligned)
            }.frame(height: 188)
        }
    }
    private func variantsPage(_ family: WidgetCatalogFamily) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(family.name + ".").font(.system(size: 35, weight: .bold)).accessibilityAddTraits(.isHeader)
                HStack {
                    Text("Variantes").font(.headline)
                    Spacer()
                    Text(String(format: "%02d diseños", family.designCount)).font(.caption).foregroundStyle(.secondary)
                }
                ForEach(family.variants) { kind in
                    if family == .classic {
                        ForEach([SmallDesign.glass, .clear, .animated, .album], id: \.rawValue) { design in
                            card(kind, design: design)
                        }
                    } else {
                        card(kind)
                    }
                }
            }.padding(20)
        }.background(background).navigationBarTitleDisplayMode(.inline)
    }
    private func designName(_ design: SmallDesign) -> String {
        switch design {
        case .glass: return "Pronóstico"
        case .clear: return "Fecha y clima"
        case .animated: return "Actividad"
        case .album: return "Álbum"
        }
    }
    private func card(_ kind: WidgetPreviewKind, design: SmallDesign? = nil) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let design, design == .animated {
                ForEach(Small21Page.allCases, id: \.rawValue) { page in
                    WidgetCatalogPreview(kind: kind, design: design, activityPage: page)
                        .frame(maxWidth: 172).frame(maxWidth: .infinity)
                }
            } else if kind == .panorama || kind == .panoramaClear || kind == .panoramaCrystal {
                ForEach([Page.home, .calendar, .weather], id: \.rawValue) { page in
                    WidgetCatalogPreview(kind: kind, page: page)
                        .frame(maxWidth: .infinity)
                }
            } else if kind.isCalendarYear {
                HStack(spacing: 10) {
                    WidgetCatalogPreview(kind: kind)
                    WidgetCatalogPreview(kind: kind, yearProgress: true)
                }.frame(maxWidth: .infinity)
            } else if let design {
                WidgetCatalogPreview(kind: kind, design: design)
                    .frame(maxWidth: 172).frame(maxWidth: .infinity)
            } else {
                WidgetCatalogPreview(kind: kind)
                    .frame(maxWidth: kind.isMedium ? .infinity : 172)
                    .frame(maxWidth: .infinity)
            }
            Text(kind.name + (design.map { " · " + designName($0) } ?? ""))
                .font(.system(size: 18, weight: .semibold)).foregroundStyle(editorialInk)
        }.frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .accessibilityElement(children: .combine)
    }
}
