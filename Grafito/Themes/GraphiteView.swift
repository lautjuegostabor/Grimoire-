import SwiftUI

private let graphite = Color(red: 0.14, green: 0.16, blue: 0.21)
private let charcoal = Color(red: 0.23, green: 0.25, blue: 0.31)
private let lilac = Color(red: 0.51, green: 0.49, blue: 0.78)
private let coral = Color(red: 0.86, green: 0.39, blue: 0.43)

struct GraphiteView: View {
    @ObservedObject var state: KeyboardState

    var body: some View {
        GeometryReader { geometry in
            let unit = max(1, (geometry.size.width - 12 - 9 * 4) / 10)
            let h = max(18, (geometry.size.height - 74) / 4)
            VStack(spacing: 5) {
                HStack(spacing: 0) {
                    if state.candidates.isEmpty {
                        Text(state.spanish ? "Español" : "English")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.65))
                    } else {
                        ForEach(state.candidates, id: \.self) { word in
                            Button(word) { state.perform(.candidate(word)) }
                                .frame(maxWidth: .infinity).lineLimit(1)
                        }
                    }
                }.frame(height: 29)
                switch state.page {
                case .letters:
                    letters("qwertyuiop", hints: Array("1234567890"), unit: unit, h: h)
                    letters(state.spanish ? "asdfghjklñ" : "asdfghjkl", hints: Array("@#€:();&!?"), unit: unit, h: h)
                    HStack(spacing: 4) {
                        key("⇧", action: .shift, h: h, fill: state.shifted ? .indigo : lilac, label: "Mayúsculas")
                        letters("zxcvbnm", hints: Array("+-/.,'\""), unit: unit, h: h)
                        key("⌫", action: .erase, h: h, fill: coral, label: "Borrar")
                    }
                case .numbers:
                    letters("1234567890", unit: unit, h: h)
                    letters("@#$%&*()-+", unit: unit, h: h)
                    HStack(spacing: 4) {
                        letters("!?.,:;/¿¡", unit: unit, h: h)
                        key("⌫", action: .erase, h: h, fill: coral, label: "Borrar")
                    }
                case .accents:
                    letters("áéíóúüñ", unit: unit, h: h)
                    letters("¿¡«»“”", unit: unit, h: h)
                    HStack(spacing: 4) {
                        key("⇧", action: .shift, h: h, fill: lilac, label: "Mayúsculas")
                        key("ABC", action: .page(.letters), h: h)
                        key("⌫", action: .erase, h: h, fill: coral, label: "Borrar")
                    }
                }
                HStack(spacing: 4) {
                    key(state.page == .numbers ? "ABC" : "123", action: .page(state.page == .numbers ? .letters : .numbers), h: h).frame(width: unit * 1.2)
                    key("áé", action: .page(.accents), h: h).frame(width: unit)
                    key(state.spanish ? "espacio" : "space", action: .space, h: h)
                    key(state.spanish ? "intro" : "return", action: .enter, h: h).frame(width: unit * 1.7)
                }
                HStack {
                    Button { state.perform(.next) } label: { Image(systemName: "globe").frame(width: 44) }
                        .accessibilityLabel("Siguiente teclado")
                    Spacer()
                    Button(state.spanish ? "ES  ›  EN" : "EN  ›  ES") { state.perform(.language) }
                        .accessibilityLabel("Cambiar idioma")
                }.font(.system(size: 13, weight: .medium, design: .rounded)).frame(height: 19)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundColor(.white).buttonStyle(.plain)
        }.background(graphite)
    }

    private func letters(_ letters: String, hints: [Character] = [], unit: CGFloat, h: CGFloat) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(letters.enumerated()), id: \.offset) { index, character in
                let value = String(character)
                let hint = hints.indices.contains(index) ? String(hints[index]) : nil
                key(state.shifted ? value.uppercased() : value, hint: hint, action: .type(value), h: h)
                    .frame(width: unit)
            }
        }
    }

    private func key(_ title: String, hint: String? = nil, action: KeyAction, h: CGFloat,
                     fill: Color = charcoal, label: String? = nil) -> some View {
        GraphiteKey(title: title, hint: hint, height: h, fill: fill, label: label,
                    tap: { state.perform(action) },
                    hold: hint.map { text in { state.perform(.type(text)) } })
    }
}

private struct GraphiteKey: View {
    let title: String
    let hint: String?
    let height: CGFloat
    let fill: Color
    let label: String?
    let tap: () -> Void
    let hold: (() -> Void)?
    @GestureState private var pressed = false

    var body: some View {
        VStack(spacing: 0) {
            if let hint { Text(hint).font(.system(size: min(10, height * 0.23), design: .rounded)).opacity(0.8) }
            Text(title).font(.system(size: min(title.count > 2 ? 16 : 23, height * 0.52), design: .rounded))
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity).frame(height: height)
        .background(RoundedRectangle(cornerRadius: 10).fill(fill.gradient))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(0.09), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.45), radius: 0.5, y: pressed ? 0 : 2)
        .brightness(pressed ? 0.1 : 0)
        .contentShape(Rectangle())
        .gesture(LongPressGesture(minimumDuration: 0.42).exclusively(before: TapGesture())
            .onEnded { value in
                switch value { case .first: (hold ?? tap)(); case .second: tap() }
            })
        .simultaneousGesture(DragGesture(minimumDistance: 0).updating($pressed) { _, down, _ in down = true })
        .accessibilityElement(children: .ignore).accessibilityLabel(label ?? title)
        .accessibilityAddTraits(.isButton).accessibilityAction { tap() }
    }
}
