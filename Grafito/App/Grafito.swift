import SwiftUI
import UIKit

@main
struct GrafitoApp: App {
    var body: some Scene {
        WindowGroup { KeyboardSettings() }
    }
}

// This screen can also be presented by the future Grimoire host.
struct KeyboardSettings: View {
    @State private var sample = ""

    @State private var automatic = KeyboardHeight.followsSystem
    @State private var height = KeyboardHeight.percent

    var body: some View {
        NavigationStack {
            Form {
                Section("Activar teclado") {
                    Text("En Ajustes, entrá a General › Teclado › Teclados › Agregar nuevo teclado y elegí Grafito.")

                }
                Section("Ajustes del teclado") {
                    Toggle("Altura del sistema", isOn: $automatic)
                        .onChange(of: automatic) { KeyboardHeight.followsSystem = $0 }
                    Slider(value: Binding(get: { Double(height) }, set: {
                        height = Int($0.rounded())
                        KeyboardHeight.percent = height
                    }), in: Double(KeyboardHeight.range.lowerBound)...Double(KeyboardHeight.range.upperBound), step: 1) {
                        Text("Altura del teclado")
                    }
                    .disabled(automatic)
                    Text(automatic ? "Altura automática" : "Altura: \(height) %")
                    Button("Restablecer altura original") {
                        height = KeyboardHeight.initial
                        KeyboardHeight.percent = height
                        automatic = true
                        KeyboardHeight.followsSystem = true
                    }
                    if KeyboardHeight.shared == nil {
                        Button("Copiar ajuste de altura") {
                            UIPasteboard.general.string = automatic ? "grafito-height:system" : "grafito-height:\(height)"
                        }
                        Text("Tu firma no permite compartir ajustes directamente. Copiá el ajuste y, en el teclado Grafito, abrí el engranaje › Altura › Aplicar ajuste de la app. Puede requerir acceso total.")
                    }
                    Text("Para usar la vibración, activá Permitir acceso total en Ajustes › General › Teclado › Teclados › Grafito.")
                }
                Section("Probá escribir") {
                    TextField("Escribí acá", text: $sample, axis: .vertical)
                    Text("Mantené presionado el globo del sistema para elegir Grafito. Para cambiar el idioma, abrí el engranaje junto a las sugerencias.")
                }
                Section("Tema Grafito") {
                    Text("Mantené una vocal y deslizá hasta el acento. Mantené espacio para mover el cursor o borrar para seguir borrando. Si una corrección cambia lo que querías escribir, tocá borrar enseguida para recuperar tu palabra.")
                }
            }.navigationTitle("Grafito")
        }
    }
}
