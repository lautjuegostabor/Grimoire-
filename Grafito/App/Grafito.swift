import SwiftUI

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
                    if KeyboardHeight.shared != nil {
                        Toggle("Altura del sistema", isOn: $automatic)
                            .onChange(of: automatic) { KeyboardHeight.followsSystem = $0 }
                        Stepper("Altura: \(height) %", value: $height, in: KeyboardHeight.range, step: 1)
                            .disabled(automatic)
                            .onChange(of: height) { KeyboardHeight.percent = $0 }
                    } else {
                        Text("Para ajustar la altura, abrí el menú Ajustes en el propio teclado.")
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
