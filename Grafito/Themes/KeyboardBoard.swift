import UIKit
import SwiftUI

private struct Slot {
    let title: String
    let action: KeyAction
    var units: CGFloat = 1
    var icon: String? = nil
    var spoken: String? = nil

    static func characters(_ text: String, units: CGFloat = 1) -> [Slot] {
        text.map { Slot(title: String($0), action: .type(String($0)), units: units) }
    }
}

struct KeyboardBoard: UIViewRepresentable {
    @ObservedObject var state: KeyboardState

    func makeUIView(context: Context) -> BoardView { BoardView() }
    func updateUIView(_ board: BoardView, context: Context) { board.update(state) }
}

final class BoardView: UIView {
    private let contacts = TypingContacts()
    private var hitMap = BoardHitMap(bounds: .zero, rows: [])

    func input(at point: CGPoint) -> UIView? {
        guard let index = hitMap.key(at: point) else { return nil }
        return cells[index].touchTarget
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha > 0.01 else { return nil }
        return input(at: point)
    }

    private struct LayoutState: Equatable {
        let page: KeyboardPage
        let spanish: Bool
        let shifted: Bool
        let locked: Bool
        let globe: Bool
        let numeric: Bool
        let symbol: String?
        let decimal: String?
        let enter: String
    }
    private var lastLayout: LayoutState?
    private var rows = [[Slot]]()
    private var cells = [KeyTile]()
    private let variants: [String: [String]] = {
        guard let url = Bundle.main.url(forResource: "KeyAlternates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let map = try? JSONDecoder().decode([String: [String]].self, from: data) else { return [:] }
        return map
    }()

    func update(_ state: KeyboardState) {
        let next = LayoutState(page: state.page, spanish: state.spanish, shifted: state.shifted,
                               locked: state.locked, globe: state.needsGlobe, numeric: state.numericPad,
                               symbol: state.fieldSymbol, decimal: state.decimalMark, enter: state.returnLabel)
        guard next != lastLayout else { return }
        lastLayout = next
        let erase = Slot(title: "⌫", action: .erase, units: 1.5, icon: "delete.left", spoken: "Borrar")
        let numeric = state.numericPad
        if numeric {
            let side = state.decimalMark
            rows = ["123","456","789"].map { Slot.characters($0) }
            rows.append([Slot(title: side ?? "", action: .type(side ?? "")),
                         Slot(title: "0", action: .type("0")), erase])
        } else {
            if state.page == .letters {
                let shift = Slot(title: "⇧", action: .shift, units: 1.5,
                                 icon: state.locked ? "capslock.fill" : (state.shifted ? "shift.fill" : "shift"),
                                 spoken: "Mayúsculas")
                rows = [Slot.characters("qwertyuiop"),
                        Slot.characters(state.spanish ? "asdfghjklñ" : "asdfghjkl"),
                        [shift] + Slot.characters("zxcvbnm") + [erase]]
            } else {
                let numbers = state.page == .numbers
                let toggle = Slot(title: numbers ? "#+=" : "123",
                                  action: .page(numbers ? .symbols : .numbers), units: 1.5)
                rows = [Slot.characters(numbers ? "1234567890" : "[]{}#%^*+="),
                        Slot.characters(numbers ? "-/:;()$&@\"" : "_\\|~<>€£¥•"),
                        [toggle] + Slot.characters(".,?!'", units: 1.4) + [erase]]
            }
            var bottom = [Slot(title: state.page == .letters ? "123" : "ABC",
                               action: .page(state.page == .letters ? .numbers : .letters), units: 1.5)]
            if state.needsGlobe {
                bottom.append(Slot(title: "◎", action: .next, icon: "globe", spoken: "Siguiente teclado"))
            }
            let symbol = state.fieldSymbol
            let occupied = bottom.reduce(CGFloat(0)) { $0 + $1.units }
            let space: CGFloat = 7.6 - occupied - (symbol == nil ? 0 : 1)
            bottom.append(Slot(title: state.spanish ? "espacio" : "space", action: .space, units: space))
            if let symbol { bottom.append(Slot(title: symbol, action: .type(symbol))) }
            bottom.append(Slot(title: state.returnLabel, action: .enter, units: 2.4))
            rows.append(bottom)
        }
        // Stable row/column identities keep a held 123 or Shift under the same touch
        // when the temporary layer has a different number of symbols.
        for (r,row) in rows.enumerated() {
            for c in 0..<10 {
                let i = r * 10 + c
                if i == cells.count {
                    let tile = KeyTile()
                    cells.append(tile)
                    addSubview(tile)
                    tile.input.board = self
                }
                let cell = cells[i]
                cell.isHidden = c >= row.count
                guard !cell.isHidden else { cell.input.cancel(); continue }
                let slot = row[c]
                let title = state.shifted ? slot.title.uppercased() : slot.title
                let fallback = ["?":["¿"], "!":["¡"], "$":["€","£","¥"]]
                let alternate = variants[(state.spanish ? "es:" : "en:") + title]
                    ?? variants["es:" + title] ?? fallback[title] ?? []
                cell.configure(slot, state: state, contacts: contacts, alternatives: alternate)
            }
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !rows.isEmpty else { return }
        var targets = [[(index: Int, frame: CGRect)]]()
        let h = bounds.height / CGFloat(rows.count)
        for (r,row) in rows.enumerated() {
            var keys = [(index: Int, frame: CGRect)]()
            let pad = rows.first?.count == 3
            let unit = bounds.width / (pad ? 3 : 10)
            let used = pad ? 3 : row.reduce(CGFloat(0)) { $0 + $1.units }
            var x = (bounds.width - used * unit) / 2
            for (c,slot) in row.enumerated() {
                let width = unit * (pad ? 1 : slot.units)
                cells[r * 10 + c].frame = CGRect(x: x, y: CGFloat(r)*h, width: width, height: h)
                if !slot.title.isEmpty { keys.append((r * 10 + c, cells[r * 10 + c].frame)) }
                x += width
            }
            targets.append(keys)
        }
        hitMap = BoardHitMap(bounds: bounds, rows: targets)
    }
}

private final class KeyTile: UIView {
    let input = TouchKey()
    private let face = UIView(), text = UILabel(), image = UIImageView()
    private let globe = UIControl()
    private weak var globeController: UIInputViewController?
    private var activate: (() -> Void)?
    var touchTarget: UIView { globe.isHidden ? input : globe }
    private var glyph = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(face)
        face.addSubview(text)
        face.addSubview(image)
        addSubview(input)
        addSubview(globe)
        globe.isHidden = true
        text.textAlignment = .center
        text.adjustsFontSizeToFitWidth = true
        text.minimumScaleFactor = 0.7
        text.textColor = .init(white: 0.92, alpha: 1)
        image.contentMode = .scaleAspectFit
        image.tintColor = text.textColor
        face.layer.cornerCurve = .continuous
        isAccessibilityElement = true
        accessibilityTraits = .keyboardKey
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(_ slot: Slot, state: KeyboardState, contacts: TypingContacts, alternatives: [String]) {
        let isDelete: Bool, isSpace: Bool
        if case .erase = slot.action { isDelete = true } else { isDelete = false }
        if case .space = slot.action { isSpace = true } else { isSpace = false }
        let regular: Bool
        if case .type = slot.action { regular = true } else { regular = false }
        let title = regular && state.shifted ? slot.title.uppercased() : slot.title
        glyph = regular
        text.text = slot.icon == nil ? title : nil
        image.image = slot.icon.flatMap { UIImage(systemName: $0) }
        let color: UIColor
        switch slot.action {
        case .shift: color = UIColor(red: 0.55, green: 0.56, blue: 0.83, alpha: 1)
        case .erase: color = UIColor(red: 0.81, green: 0.42, blue: 0.44, alpha: 1)
        default: color = UIColor(red: 0.23, green: 0.24, blue: 0.29, alpha: 1)
        }
        face.isHidden = title.isEmpty
        input.isUserInteractionEnabled = !title.isEmpty
        isAccessibilityElement = !title.isEmpty
        face.backgroundColor = color
        let tap = { state.perform(slot.action) }
        activate = tap
        accessibilityLabel = slot.spoken ?? title
        var config = KeyTouchSurface(contacts: contacts, title: title, options: alternatives,
            repeatDelete: isDelete, moveCursor: isSpace, down: { state.touchFeedback() },
            tap: tap, tapAt: { offset in
                if case .type(let value) = slot.action { state.typeAt(value, offset: offset) } else { tap() }
            }, alternate: { state.perform(.type($0)) }, move: { state.perform(.cursor($0)) })
        if case .page(.numbers) = slot.action, state.page == .letters {
            config.beginLayer = tap
            config.restoreLayer = { state.perform(.page(.letters)) }
        } else if case .shift = slot.action {
            config.beginLayer = tap
        }
        input.configuration = config
        if case .next = slot.action {
            globe.isHidden = false
            if globeController !== state.controller {
                globe.removeTarget(nil, action: nil, for: .allEvents)
                globe.addTarget(state.controller, action: #selector(UIInputViewController.handleInputModeList(from:with:)), for: .allTouchEvents)
                globeController = state.controller
            }
        } else {
            globe.isHidden = true
        }
    }

    override func accessibilityActivate() -> Bool { activate?(); return true }
    override func layoutSubviews() {
        super.layoutSubviews()
        input.frame = bounds
        globe.frame = bounds
        face.frame = bounds.insetBy(dx: min(3,bounds.width * 0.07), dy: min(4,bounds.height * 0.075))
        face.layer.cornerRadius = min(10,face.bounds.height * 0.20)
        text.frame = face.bounds
        let sizeForLabel = min(glyph ? 27 : 18, face.bounds.height * (glyph ? 0.68 : 0.46))
        text.font = UIFont(name: "VolteRounded-Bold", size: sizeForLabel) ?? .systemFont(ofSize: sizeForLabel)
        let size = min(23,face.bounds.height * 0.57)
        image.frame = CGRect(x:(face.bounds.width-size)/2,y:(face.bounds.height-size)/2,width:size,height:size)
    }
}
