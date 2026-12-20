import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

precondition(ContextModel.greeting(in: "hola como estas")?.replacement == "Hola, ¿cómo estás")
precondition(ContextModel.greeting(in: "como estas galletas") == nil)
precondition(ContextModel.greeting(in: "¿como estas")?.replacement == "Cómo estás")
precondition(ContextModel.previous("vos podes", dropping: 5) == "vos")
precondition(ContextModel.edgeEvidence(word: "hols", candidate: "hola", offsets: [0,0,0,-0.9]) > 0.8)
precondition(ContextModel.edgeEvidence(word: "hols", candidate: "hola", offsets: [0,0,0,0.9]) == 0)
precondition(LanguageSupport.regionalWords.contains("podés"))
precondition(grafitoWordScore(1,20,6,0.9,0) > grafitoWordScore(0,20,0,0,0))
precondition(grafitoMayReplace(6,5.8,0,0) == 0)
precondition(grafitoMayReplace(8,3,1,0) == 0)
precondition(grafitoMayReplace(8,3,1,1) != 0)
print("Grafito: correction rules OK")

var spanish = ContextModel(language: "test-fixture")
spanish.counts = ["hola": 100, "habla": 30, "casa": 40]
precondition(spanish.typingRepairs("hloa", previous: "").contains("hola"))
precondition(spanish.typingRepairs("holaa", previous: "").contains("hola"))
precondition(spanish.typingRepairs("hols", previous: "").contains("hola"))
precondition(spanish.typingRepairs("xyz", previous: "").isEmpty)

let catalogURL = URL(fileURLWithPath: "Resources/Expressions.json")
let expressions = try JSONDecoder().decode(ExpressionCatalog.self, from: Data(contentsOf: catalogURL))
precondition(expressions.en.count == 296)
precondition(expressions.match(context: "Happy Birthday", word: "Birthday", spanish: false)?.value == "🎂")
precondition(expressions.match(context: "Tomamos mate", word: "mate", spanish: true)?.value == "🧉")
precondition(expressions.match(context: "Sí, por favor", word: "favor", spanish: true)?.text == "por favor")
precondition(expressions.match(context: "pop bottles", word: "bottles", spanish: false)?.text == "pop bottles")
precondition(expressions.match(context: "remate", word: "remate", spanish: true) == nil)
precondition(expressions.match(context: "completamente diferente", word: "mate", spanish: true) == nil)
precondition(expressions.groups.count == 7)
for group in expressions.groups {
    precondition(!group.items.isEmpty && Set(group.items).count == group.items.count)
}

precondition(spanish.typingRepairs("habl", previous: "").contains("habla"))
precondition(spanish.typingRepairs("hbl", previous: "").isEmpty)
precondition(!spanish.typingRepairs("habl", previous: "", includeOmissions: false).contains("habla"))

let spanishIndex = SpanishPrediction(url: URL(fileURLWithPath: "Resources/es-ar.sqlite"))!
func predictions(_ text: String, _ word: String = "") -> SpanishPrediction.Suggestions {
    spanishIndex.suggest(before: text[...], word: word)
}
precondition(predictions("muchas ").completions.first == "gracias")
precondition(predictions("buenos ").completions.first == "días")
precondition(predictions("fin de ").completions.first == "semana")
precondition(predictions("te quiero ").completions.first == "mucho")
precondition(predictions("fin de ", "sem").completions.first == "semana")
precondition(predictions("muchas ", "gracais").repairs.first?.word == "gracias")
precondition(predictions("cómo ", "estas").repairs.contains { $0.word == "estás" && $0.contextual })
precondition(SpanishPrediction.historyTokens("fin. De "[...]) == ["De"])
precondition(SpanishPrediction.historyTokens("fin\n"[...]).isEmpty)

let boardSize = CGRect(x: 0, y: 0, width: 320, height: 120)
let boardRows = [[(index: 0, frame: CGRect(x: 0, y: 0, width: 160, height: 60)),
                  (index: 1, frame: CGRect(x: 160, y: 0, width: 160, height: 60))],
                 [(index: 2, frame: CGRect(x: 32, y: 60, width: 127, height: 60)),
                  (index: 3, frame: CGRect(x: 161, y: 60, width: 127, height: 60))]]
let hitMap = BoardHitMap(bounds: boardSize, rows: boardRows)
for y in 0..<120 {
    for x in 0..<320 {
        let expected = (y >= 60 ? 2 : 0) + (x >= 160 ? 1 : 0)
        precondition(hitMap.key(at: CGPoint(x: CGFloat(x), y: CGFloat(y))) == expected)
    }
}
precondition(hitMap.key(at: CGPoint(x: 4, y: -1)) == nil)
print("Grafito: es_AR predictions, repairs and continuous key targets OK")
