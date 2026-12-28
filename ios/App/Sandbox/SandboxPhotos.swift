#if APP_SANDBOX
import Photos   // Only for Apple's plain lists of values. They touch nothing.
import SwiftUI
import Synchronization

// The test app's own versions of Apple's Photos types, with the same names.
// Swift picks a type from the app over an imported one, so Postprint's code
// talks to these without changing a line, and the test app ends up without a
// single call to the real Photos.

// MARK: - Looking for photos

nonisolated final class PHFetchOptions: NSObject {
    var predicate: NSPredicate?
    var sortDescriptors: [NSSortDescriptor]?
    var fetchLimit = 0
}

nonisolated final class PHFetchResult<ObjectType: AnyObject>: NSObject {
    private let items: [ObjectType]
    init(_ items: [ObjectType]) { self.items = items }
    var count: Int { items.count }
    func objects(at places: IndexSet) -> [ObjectType] { places.map { items[$0] } }
}

nonisolated final class PHAsset: NSObject, @unchecked Sendable {
    private let photo: SandboxLibrary.Photo
    init(_ photo: SandboxLibrary.Photo) { self.photo = photo }

    @objc var localIdentifier: String { photo.id }
    @objc var creationDate: Date? { photo.date }
    @objc var mediaSubtypes: UInt { photo.isScreenshot ? PHAssetMediaSubtype.photoScreenshot.rawValue : 0 }

    static func fetchAssets(with type: PHAssetMediaType, options: PHFetchOptions?) -> PHFetchResult<PHAsset> {
        var found = SandboxLibrary.visible.map(PHAsset.init)
        // The app's own search, as it wrote it.
        if let predicate = options?.predicate { found = found.filter { predicate.evaluate(with: $0) } }
        if let order = options?.sortDescriptors, !order.isEmpty { found = (found as NSArray).sortedArray(using: order) as! [PHAsset] }
        if let limit = options?.fetchLimit, limit > 0 { found = Array(found.prefix(limit)) }
        return PHFetchResult(found)
    }

    static func fetchAssets(withLocalIdentifiers ids: [String], options: PHFetchOptions?) -> PHFetchResult<PHAsset> {
        let wanted = Set(ids)
        return PHFetchResult(SandboxLibrary.visible.filter { wanted.contains($0.id) }.map(PHAsset.init))
    }
}

// MARK: - Opening them

nonisolated let PHImageResultIsInCloudKey = "PHImageResultIsInCloudKey", PHImageErrorKey = "PHImageErrorKey"

nonisolated final class PHImageRequestOptions: NSObject {
    var deliveryMode = PHImageRequestOptionsDeliveryMode.opportunistic
    var isNetworkAccessAllowed = false
}

nonisolated final class PHImageManager: NSObject, @unchecked Sendable {
    private static let only = PHImageManager()
    static func `default`() -> PHImageManager { only }

    func requestImageDataAndOrientation(
        for asset: PHAsset, options: PHImageRequestOptions?,
        resultHandler: @escaping @Sendable (Data?, String?, CGImagePropertyOrientation, [AnyHashable: Any]?) -> Void
    ) {
        let id = asset.localIdentifier, fromCloud = options?.isNetworkAccessAllowed ?? false
        DispatchQueue.global(qos: .userInitiated).async {
            let (data, isInCloud) = SandboxLibrary.open(id, fromCloud: fromCloud)
            resultHandler(data, nil, .up, [PHImageResultIsInCloudKey: isInCloud])
        }
    }
}

// MARK: - The library

nonisolated struct PHPhotosError: Error {
    enum Code { case userCancelled, accessUserDenied }
    let code: Code
}

nonisolated final class PHChange: NSObject {}

nonisolated protocol PHPhotoLibraryChangeObserver: AnyObject, Sendable { func photoLibraryDidChange(_ change: PHChange) }

nonisolated final class PHPhotoLibrary: NSObject, @unchecked Sendable {
    private static let only = PHPhotoLibrary()
    static func shared() -> PHPhotoLibrary { only }

    static func authorizationStatus(for level: PHAccessLevel) -> PHAuthorizationStatus { SandboxLibrary.read(\.access) }

    private struct Someone: Sendable { weak var observer: (any PHPhotoLibraryChangeObserver)? }
    private let watching = Mutex<[Someone]>([])

    func register(_ observer: any PHPhotoLibraryChangeObserver) { watching.withLock { $0.append(Someone(observer: observer)) } }

    /// Something came in, or was deleted. Like Apple's, from a thread of its own.
    static func tell() {
        let all = only.watching.withLock { $0 }
        DispatchQueue.global().async { all.forEach { $0.observer?.photoLibraryDidChange(PHChange()) } }
    }

    static func requestAuthorization(for level: PHAccessLevel) async -> PHAuthorizationStatus {
        let known = SandboxLibrary.read(\.access)
        guard known == .notDetermined else { return known }
        let answer: PHAuthorizationStatus = await SandboxScreen.ask("«Postprint pruebas» quiere acceder a tus fotos", [
            .init(label: "Permitir acceso completo", identifier: "sandbox.access.all", answer: .authorized),
            .init(label: "Limitar acceso…", identifier: "sandbox.access.some", answer: .limited),
            .init(label: "No permitir", identifier: "sandbox.access.none", style: .cancel, answer: .denied),
        ])
        SandboxLibrary.change { $0.access = answer }
        return answer
    }

    /// Asks before deleting, like iOS, and throws the same if the answer is no.
    func performChanges(_ changes: @escaping @Sendable () -> Void) async throws {
        PHAssetChangeRequest.asked.withLock { $0 = [] }
        changes()
        let ids = Set(PHAssetChangeRequest.asked.withLock { $0 })
        let isAllowed = await SandboxScreen.ask("¿Permitir que «Postprint pruebas» elimine \(ids.count) fotos?", [
            .init(label: "Eliminar", identifier: "sandbox.delete.allow", style: .destructive, answer: true),
            .init(label: "No permitir", identifier: "sandbox.delete.cancel", style: .cancel, answer: false),
        ])
        guard isAllowed else { throw PHPhotosError(code: .userCancelled) }
        SandboxLibrary.change { state in
            state.deleted += state.photos.map(\.id).filter(ids.contains)
            state.photos.removeAll { ids.contains($0.id) }
        }
        Self.tell()
    }
}

nonisolated enum PHAssetChangeRequest {
    fileprivate static let asked = Mutex<[String]>([])
    static func deleteAssets(_ assets: PHFetchResult<PHAsset>) {
        let ids = assets.objects(at: IndexSet(integersIn: 0..<assets.count)).map(\.localIdentifier)
        asked.withLock { $0 += ids }
    }
}

// MARK: - Choosing one

// Apple's shows the real photos even without permission. This one lists the
// invented ones, by their name.

nonisolated enum PHPickerFilter { case screenshots, images }

nonisolated struct PhotosPickerItem: Equatable, Hashable, Sendable {
    let id: String
    func loadTransferable(type: Data.Type) async throws -> Data? {
        let id = id
        return await Task.detached { SandboxLibrary.open(id, fromCloud: true).data }.value
    }
}

struct PhotosPicker<Label: View>: View {
    @Binding var selection: PhotosPickerItem?
    let matching: PHPickerFilter
    @ViewBuilder let label: Label
    @State private var isOpen = false

    private var photos: [SandboxLibrary.Photo] { SandboxLibrary.read(\.photos).filter { matching == .images || $0.isScreenshot } }

    init(selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter, @ViewBuilder label: () -> Label) {
        (_selection, self.matching, self.label) = (selection, matching, label())
    }

    var body: some View {
        Button { isOpen = true } label: { label }
            .sheet(isPresented: $isOpen) {
                List(photos.prefix(40), id: \.id) { photo in
                    Button(photo.id) {
                        isOpen = false
                        selection = PhotosPickerItem(id: photo.id)
                    }
                    .accessibilityIdentifier("sandbox.pick.\(photo.id)")
                }
            }
    }
}
#endif
