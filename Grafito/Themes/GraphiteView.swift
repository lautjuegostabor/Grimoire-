import SwiftUI
import CoreText

private enum Ink {
    private static let register: Void = {
        if let url = Bundle.main.url(forResource: "VolteRounded-Bold", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
    static func font(_ size: CGFloat) -> Font {
        _ = register
        return .custom("VolteRounded-Bold", fixedSize: size)
    }
}

struct GraphiteView: View {
    @ObservedObject var state: KeyboardState

    var body: some View {
        GeometryReader { box in
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    suggestions
                    settings.frame(width: 34)
                }
                .frame(height: min(40, box.size.height * 0.16))
                KeyboardBoard(state: state)
            }
            .foregroundColor(Color(uiColor: .label)).buttonStyle(.plain)
        }
    }

    private var settings: some View {
        Menu {
            Button(state.spanish ? "Cambiar a inglés" : "Switch to Spanish") { state.perform(.language) }
            if state.fullAccess {
                Button(state.vibration ? "Desactivar vibración" : "Activar vibración") { state.perform(.haptic) }
            } else {
                Text("Para vibrar, activá Permitir acceso total en los ajustes del teclado.")
            }
            if KeyboardHeight.shared == nil {
                Menu("Altura") {
                    Button("Del sistema") { state.useSystemHeight() }
                    ForEach(Array(KeyboardHeight.range), id: \.self) { percent in
                        Button("\(percent) %") { state.adjustLocalHeight(percent) }
                    }
                }
            }
        } label: {
            Image(systemName: "gearshape").frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityLabel("Ajustes")
    }

    private var suggestions: some View {
        HStack(spacing: 0) {
            ForEach(0..<3) { slot in
                if slot != 0 {
                    Capsule().fill(Color(uiColor: .separator)).frame(width: 2, height: 20)
                }
                let candidateIndex = slot - (state.originalSuggestion == nil ? 0 : 1)
                if slot == 0, let original = state.originalSuggestion {
                    Button { state.perform(.undoCorrection) } label: {
                        Text("↶ " + original).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }.accessibilityLabel("Recuperar " + original)
                } else if state.candidates.indices.contains(candidateIndex) {
                    let word = state.candidates[candidateIndex]
                    Button { state.perform(.candidate(word)) } label: {
                        Text(word).lineLimit(1).minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    Color.clear.frame(maxWidth: .infinity).accessibilityHidden(true)
                }
            }
        }.font(Ink.font(14))
    }

}
