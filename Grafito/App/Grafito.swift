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

    var body: some View {
        NavigationStack {
            Form {
                Section("Activar teclado") {
                    Text("En Ajustes, entrá a General › Teclado › Teclados › Agregar nuevo teclado y elegí Grafito.")

                }
                Section("Probá escribir") {
                    TextField("Escribí acá", text: $sample, axis: .vertical)
                    Text("Mantené presionado el globo del sistema para elegir Grafito. Tocá ES o EN para cambiar el idioma.")
                }
                Section("Tema Grafito") {
                    Text("Mantené una vocal y deslizá hasta el acento. Mantené espacio para mover el cursor o borrar para seguir borrando. Si una corrección cambia lo que querías escribir, tocá borrar enseguida para recuperar tu palabra.")
                }
            }.navigationTitle("Grafito")
        }
    }
}
