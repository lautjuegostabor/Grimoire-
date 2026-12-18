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
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section("Activar teclado") {
                    Text("En Ajustes, entrá a General › Teclado › Teclados › Agregar nuevo teclado y elegí Grafito.")
                    Button("Abrir ajustes de la app") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                Section("Probá escribir") {
                    TextField("Escribí acá", text: $sample, axis: .vertical)
                    Text("Mantené presionado el globo del sistema para elegir Grafito. Tocá ES o EN para cambiar el idioma.")
                }
                Section("Tema Grafito") {
                    Text("Mantené una letra para escribir su símbolo superior. La tecla áé abre las vocales acentuadas.")
                }
            }.navigationTitle("Grafito")
        }
    }
}
