import SwiftUI
import Combine
import Photos
import UIKit

struct AlbumViewerRoute: Identifiable {
    let album: String
    let asset: String
    var id: String { album + "|" + asset }
}

// Read only the chosen album. Never write to Photos or create duplicate files.
@MainActor private final class AlbumViewerModel: ObservableObject {
    @Published var assets: PHFetchResult<PHAsset>?
    @Published var index = 0
    @Published var title = ""
    @Published var error: String?
    func load(_ route: AlbumViewerRoute) {
        guard AlbumLibrary.authorized else { error = "Permití el acceso a Fotos para ver este álbum."; return }
        guard let collection = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [route.album], options: nil).firstObject else {
            error = "El álbum ya no está disponible."; return
        }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let result = PHAsset.fetchAssets(in: collection, options: options)
        guard let selected = PHAsset.fetchAssets(withLocalIdentifiers: [route.asset], options: nil).firstObject else {
            error = "La fotografía ya no está disponible."; return
        }
        let offset = result.index(of: selected)
        guard offset != NSNotFound, offset < result.count else {
            error = "La fotografía ya no pertenece al álbum seleccionado."; return
        }
        title = collection.localizedTitle ?? "Álbum"
        index = offset
        assets = result
    }
    var visibleIndices: [Int] {
        guard let assets, assets.count > 0 else { return [] }
        return Array(max(0,index-1)...min(assets.count-1,index+1))
    }
}

@MainActor struct GrimoireAlbumViewer: View {
    let route: AlbumViewerRoute
    @StateObject private var model = AlbumViewerModel()
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(model.title.isEmpty ? "Álbum" : model.title).font(.headline)
                        if let assets = model.assets {
                            Text("\(model.index + 1) de \(assets.count)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Cerrar", systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly)
                        .padding(10).accessibilityLabel("Cerrar")
                }.padding()
                if let assets = model.assets {
                    TabView(selection: $model.index) {
                        ForEach(model.visibleIndices, id: \.self) { i in
                            AlbumViewerPage(asset: assets.object(at: i)).tag(i)
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never))
                } else if let error = model.error {
                    Spacer()
                    Text(error).multilineTextAlignment(.center).padding()
                    Spacer()
                } else {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            }.foregroundStyle(.white)
        }
        .preferredColorScheme(.dark)
        .task(id: route.id) { model.load(route) }
    }
}

// One cancellable local PhotoKit request per visible page, with bounded resolution.
private struct AlbumViewerPage: View {
    let asset: PHAsset
    @State private var image: UIImage?
    @State private var requestID: PHImageRequestID?
    @State private var generation = UUID()
    @State private var unavailable = false
    var body: some View {
        Group {
            if let image { AlbumZoomImage(image: image) }
            else if unavailable { Text("Fotografía no disponible").foregroundStyle(.secondary) }
            else { ProgressView() }
        }
        .onAppear { load() }
        .onDisappear { cancel() }
    }
    private func cancel() {
        generation = UUID()
        if let requestID { PHImageManager.default().cancelImageRequest(requestID) }
        requestID = nil
        image = nil
    }
    private func load() {
        cancel()
        unavailable = false
        let token = generation
        let scale = min(1.0, 3072.0 / Double(max(1,max(asset.pixelWidth,asset.pixelHeight))))
        let size = CGSize(width: max(1, CGFloat(Double(asset.pixelWidth)*scale)), height: max(1, CGFloat(Double(asset.pixelHeight)*scale)))
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = false
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .exact
        requestID = PHImageManager.default().requestImage(for: asset, targetSize: size, contentMode: .aspectFit, options: options) { result, info in
            let degraded = info?[PHImageResultIsDegradedKey] as? Bool == true
            DispatchQueue.main.async {
                guard generation == token else { return }
                if let result { image = result }
                else if !degraded && image == nil { unavailable = true }
            }
        }
    }
}

private struct AlbumZoomImage: UIViewRepresentable {
    let image: UIImage
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.minimumZoomScale = 1
        scroll.maximumZoomScale = 4
        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.bouncesZoom = true
        scroll.delegate = context.coordinator
        scroll.panGestureRecognizer.isEnabled = false
        let view = context.coordinator.imageView
        view.contentMode = .scaleAspectFit
        view.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            view.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            view.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            view.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            view.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        return scroll
    }
    func updateUIView(_ scroll: UIScrollView, context: Context) {
        let view = context.coordinator.imageView
        if view.image !== image { view.image = image; scroll.setZoomScale(1, animated: false) }
    }
    final class Coordinator: NSObject, UIScrollViewDelegate {
        let imageView = UIImageView()
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }
        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            scrollView.panGestureRecognizer.isEnabled = scrollView.zoomScale > 1.01
        }
    }
}
