import SwiftUI
import CoreText

private enum Ink {
    static func rgb(_ hex: UInt32) -> Color {
        Color(.sRGB, red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255, opacity: 1)
    }
    static let face = rgb(0x3A3C48), rim = rgb(0x424451)
    static let shadow = rgb(0x22252C), space = rgb(0x383B44), rule = rgb(0x3A3D46)
    static let letters = rgb(0xCDD0D8), icons = rgb(0xC9CDD0)
    static let lavender = rgb(0x8C8FD4), lavenderRim = rgb(0x6E71A6)
    static let coral = rgb(0xEE8788), coralRim = rgb(0xCE6A6A)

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

private enum KeyStyle { case normal, band, shift, erase, space, bare }

struct GraphiteView: View {
    @StateObject private var contacts = TypingContacts()
    @ObservedObject var state: KeyboardState

    var body: some View {
        GeometryReader { box in
            let width = box.size.width
            let height = box.size.height
            let gap = width * 0.011
            let inset = width * 0.008
            let inner = width - 2 * inset
            let unit = (inner - 9 * gap) / 10
            let rowGap = height * 0.018
            let h = min(unit * 1.28, height * 0.184) + rowGap
            VStack(spacing: 0) {
                suggestions
                    .frame(height: max(0, height * 0.13 - rowGap / 2))
                VStack(spacing: 0) {
                    switch state.page {
                    case .letters:
                        row("qwertyuiop", hints: "1234567890", unit: unit, gap: gap, h: h)
                        row(state.spanish ? "asdfghjklñ" : "asdfghjkl",
                            hints: "@#€:();&!?", unit: unit, gap: gap, h: h)
                        HStack(spacing: gap) {
                            key("⇧", action: .shift, style: .shift, h: h, label: "Mayúsculas")
                            row("zxcvbnm", hints: "+-/.,'\"", unit: unit, gap: gap, h: h, bands: true)
                            key("⌫", action: .erase, style: .erase, h: h, label: "Borrar")
                        }
                    case .numbers:
                        row("1234567890", unit: unit, gap: gap, h: h)
                        row("@#$%&*()-+", unit: unit, gap: gap, h: h)
                        HStack(spacing: gap) {
                            row("!?.,:;/¿¡", unit: unit, gap: gap, h: h)
                            key("⌫", action: .erase, style: .erase, h: h, label: "Borrar")
                        }
                    case .accents:
                        row("áéíóúüñ", unit: unit, gap: gap, h: h)
                        row("¿¡«»“”", unit: unit, gap: gap, h: h)
                        HStack(spacing: gap) {
                            key("⇧", action: .shift, style: .shift, h: h, label: "Mayúsculas")
                            key("ABC", action: .page(.letters), h: h)
                            key("⌫", action: .erase, style: .erase, h: h, label: "Borrar")
                        }
                    }
                    HStack(spacing: 0) {
                        key(state.page == .numbers ? "ABC" : "123",
                            action: .page(state.page == .numbers ? .letters : .numbers), style: .bare, h: h)
                            .frame(width: inner * 0.125)
                        if let symbol = state.fieldSymbol {
                            key(symbol, action: .type(symbol), style: .bare, h: h)
                        } else {
                            key("áé", action: .page(.accents), style: .bare, h: h, label: "Acentos")
                        }
                        key(state.spanish ? "espacio" : "space", action: .space, style: .space, h: h)
                            .frame(width: inner * 0.466)
                        key(state.returnLabel, action: .enter, style: .bare, h: h)
                            .frame(width: inner * 0.258)
                    }
                }
                HStack {
                    if state.needsGlobe {
                        Button { state.perform(.next) } label: { Image(systemName: "globe") }
                            .accessibilityLabel("Siguiente teclado")
                    }
                    Spacer()
                    Button(state.spanish ? "Español" : "English") { state.perform(.language) }
                        .accessibilityLabel("Cambiar idioma")
                    Spacer()
                    Menu("Ajustes") {
                        if state.fullAccess {
                            Button(state.vibration ? "Desactivar vibración" : "Activar vibración") {
                                state.perform(.haptic); state.touchFeedback()
                            }
                        } else {
                            Text("Para vibrar, activá Permitir acceso total en Ajustes de iOS › Teclados › Grafito.")
                        }
                        if KeyboardHeight.shared == nil {
                            Menu("Altura") {
                                ForEach(Array(KeyboardHeight.range), id: \.self) { percent in
                                    Button("\(percent) %") { state.adjustLocalHeight(percent) }
                                }
                            }
                        } else {
                            Text("Podés cambiar la altura desde la app Grafito.")
                        }
                    }
                }
                .padding(.horizontal, width * 0.06)
                .font(Ink.font(min(13, height * 0.05)))
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, inset)
            .foregroundColor(Color(uiColor: .label)).buttonStyle(.plain)
        }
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

    private func row(_ letters: String, hints: String = "", unit: CGFloat, gap: CGFloat,
                     h: CGFloat, bands: Bool = false) -> some View {
        let symbols = Array(hints)
        return HStack(spacing: 0) {
            ForEach(Array(letters.enumerated()), id: \.offset) { index, char in
                let value = String(char)
                key(state.shifted ? value.uppercased() : value, action: .type(value),
                    style: bands && index < 4 ? .band : .normal,
                    hint: symbols.indices.contains(index) ? String(symbols[index]) : nil, h: h,
                    leadingPad: index == 0 ? 0 : gap / 2, trailingPad: index == letters.count - 1 ? 0 : gap / 2)
                    .frame(width: unit + (index == 0 || index == letters.count - 1 ? gap / 2 : gap))
            }
        }
    }

    private func key(_ title: String, action: KeyAction, style: KeyStyle = .normal,
                     hint: String? = nil, h: CGFloat, label: String? = nil, leadingPad: CGFloat = 0, trailingPad: CGFloat = 0) -> some View {
        let accents = ["a":"á", "e":"é", "i":"í", "o":"ó", "u":"úü", "n":"ñ", "?":"¿", "!":"¡"]
        let symbols = hint.map { [$0] } ?? []
        let letters = (accents[title.lowercased()] ?? "").map(String.init)
        let variants = state.spanish ? letters + symbols : symbols + letters
        let tap = { state.perform(action) }
        return ZStack {
            if style != .bare { keyCap(style, height: h).padding(.vertical, h * 0.045) }
            if style == .shift || style == .erase {
                Canvas { context, size in
                    let w = size.width, h = size.height
                    let middle = CGPoint(x: w * 0.31, y: h * 0.5)
                    func arm(_ y: CGFloat, _ opacity: Double) {
                        var line = Path()
                        line.move(to: CGPoint(x: w * 0.68, y: h * y))
                        line.addLine(to: middle)
                        context.stroke(line, with: .color(Ink.letters.opacity(opacity)),
                                       style: StrokeStyle(lineWidth: w * 0.26, lineCap: .round))
                    }
                    arm(0.17, 0.70)
                    arm(0.83, 1)
                }
                .frame(width: h * 0.32, height: h * 0.32)
                .rotationEffect(.degrees(style == .shift ? 90 : 0))
                if style == .shift && state.shifted {
                    Capsule().fill(Ink.letters).frame(width: state.locked ? 12 : 6, height: 2)
                        .offset(y: h * 0.24)
                }
            } else {
                if let hint {
                    Text(hint).font(Ink.font(h * 0.18)).offset(y: -h * 0.265)
                }
                Text(title).lineLimit(1).minimumScaleFactor(0.72)
                    .font(.system(size: h * (style == .normal || style == .band ? 0.46 : 0.36), weight: .regular, design: .rounded))
                    .offset(y: hint == nil ? 0 : h * 0.115)
            }
        }
        .foregroundColor(style == .bare ? Color(uiColor: .label) : Ink.letters)
        .padding(.leading, leadingPad).padding(.trailing, trailingPad)
        .frame(maxWidth: .infinity).frame(height: h)
        .overlay(KeyTouchSurface(contacts: contacts, title: title, options: variants, repeatDelete: style == .erase,
                                 moveCursor: style == .space, down: { state.touchFeedback() },
                                 tap: tap, tapAt: { offset in
                                    if case .type(let text) = action { state.typeAt(text, offset: offset) }
                                    else { tap() }
                                 }, alternate: { state.perform(.type($0)) },
                                 move: { state.perform(.cursor($0)) }))
        .accessibilityElement(children: .ignore).accessibilityLabel(label ?? title)
        .accessibilityAddTraits(.isButton).accessibilityAction { tap() }
    }

    private func keyCap(_ style: KeyStyle, height h: CGFloat) -> some View {
        let radius = h * 0.285
        let border = h * (style == .shift || style == .erase ? 0.09 : 0.065)
        let face = style == .shift ? Ink.lavender : style == .erase ? Ink.coral : style == .space ? Ink.space : Ink.face
        let rim = style == .shift ? Ink.lavenderRim : style == .erase ? Ink.coralRim : Ink.rim
        return ZStack {
            RoundedRectangle(cornerRadius: radius).fill(Ink.shadow).offset(y: h * 0.042)
            RoundedRectangle(cornerRadius: radius).fill(rim)
            RoundedRectangle(cornerRadius: max(1, radius - border)).fill(face)
                .overlay(alignment: .top) {
                    if style == .band { Rectangle().fill(rim).frame(height: h * 0.40) }
                }
                .clipShape(RoundedRectangle(cornerRadius: max(1, radius - border)))
                .padding(border)
        }
    }
}
