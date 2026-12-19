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
