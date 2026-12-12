import Foundation

/// The widget extension owns the original artwork. Its containing app can
/// render illustrative previews from those same bundled resources.
enum WidgetArtwork {
    static let bundle: Bundle = {
        #if GRIMOIRE_HOST
        if let url = Bundle.main.builtInPlugInsURL?.appendingPathComponent("GrimoireWidgetsExtension.appex"),
           let resources = Bundle(url: url) { return resources }
        #endif
        return .main
    }()
    // Legacy rendition names live in an immutable resource bundle. Its exact
    // catalogue is shipped alongside, not substituted for any target's catalogue.
    static let catalogBundle: Bundle = {
        guard let url = bundle.url(forResource: "LegacyArtwork", withExtension: "bundle"),
              let artwork = Bundle(url: url) else {
            return bundle // Release verification rejects a missing resource bundle.
        }
        return artwork
    }()
}
