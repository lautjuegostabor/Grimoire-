import Foundation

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
