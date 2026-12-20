import UIKit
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
    @State private var showsFaces = false
    @State private var groupIndex = 0

    var body: some View {
        GeometryReader { box in
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    if showsFaces && !state.numericPad {
                        groupPicker
                    } else {
                        suggestions
                    }
                    if !state.numericPad && !state.expressions.groups.isEmpty {
                        Button { showsFaces.toggle() } label: {
                            Image(systemName: showsFaces ? "keyboard" : "face.smiling")
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .frame(width: 36)
                        .accessibilityLabel(showsFaces ? "Volver al teclado" : "Caritas")
                    }
                    settings.frame(width: 34)
                }
                .frame(height: min(40, box.size.height * 0.16))
                if showsFaces && !state.numericPad && state.expressions.groups.indices.contains(groupIndex) {
                    faceGrid
                } else {
                    KeyboardBoard(state: state)
                }
            }
            .foregroundColor(Color(uiColor: .label)).buttonStyle(.plain)
        }
    }

    private var groupPicker: some View {
        Menu {
            ForEach(state.expressions.groups.indices, id: \.self) { index in
                Button(state.expressions.groups[index].label) { groupIndex = index }
            }
        } label: {
            HStack {
                Text(state.expressions.groups.indices.contains(groupIndex) ? state.expressions.groups[groupIndex].label : "")
                Image(systemName: "chevron.down")
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.accessibilityLabel("Elegir categoría de caritas")
    }

    private var faceGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))]) {
                ForEach(state.expressions.groups[groupIndex].items, id: \.self) { face in
                    Button { state.insertExpression(face) } label: {
                        Text(face).lineLimit(1).minimumScaleFactor(0.55)
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                }
            }.padding(.horizontal, 4)
        }.id(groupIndex)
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
                    Button("Aplicar ajuste de la app") {
                        guard let value = UIPasteboard.general.string,
                              value.hasPrefix("grafito-height:") else { return }
                        let setting = String(value.dropFirst("grafito-height:".count))
                        if setting == "system" { state.useSystemHeight() }
                        else if let percent = Int(setting), KeyboardHeight.range.contains(percent) {
                            state.adjustLocalHeight(percent)
                        }
                    }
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
