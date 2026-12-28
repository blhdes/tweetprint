import CoreGraphics
import Foundation
import Photos

/// The screenshots in the photo library. They are only opened here, on the iPhone.
nonisolated enum Screenshots {
    enum Opened { case image(CGImage), inCloud, failed }

    static func askAccess() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    /// Without asking for it.
    static var canSeeAll: Bool { PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized }

    /// Newest first.
    static func all() -> [PHAsset] { newest(0) }

    static func last() -> PHAsset? { newest(1).first }

    /// Newest first, and only the first ones if there are many.
    static func all(after date: Date, upTo limit: Int) -> [PHAsset] { newest(limit, after: date) }

    /// 0 is all of them.
    private static func newest(_ limit: Int, after date: Date? = nil) -> [PHAsset] {
        let options = PHFetchOptions()
        let isScreenshot = NSPredicate(format: "(mediaSubtypes & %d) != 0", PHAssetMediaSubtype.photoScreenshot.rawValue)
        let isNew = date.map { NSPredicate(format: "creationDate > %@", $0 as NSDate) }
        options.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [isScreenshot, isNew].compactMap(\.self))
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = limit
        let found = PHAsset.fetchAssets(with: .image, options: options)
        return found.objects(at: IndexSet(integersIn: 0..<found.count))
    }

    /// With "Optimize iPhone Storage" the old ones are only in the person's
    /// iCloud: they are downloaded only if `fromCloud` is true.
    static func open(_ asset: PHAsset, fromCloud: Bool) async -> Opened {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = fromCloud
        return await withCheckedContinuation { answer in
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
                if let data, let image = CGImage.decode(data) {
                    answer.resume(returning: .image(image))
                } else if !fromCloud, info?[PHImageResultIsInCloudKey] as? Bool == true {
                    answer.resume(returning: .inCloud)
                } else {
                    print("Screenshots: \(asset.localIdentifier) can't be opened: \(info?[PHImageErrorKey] ?? "no reason given")")
                    answer.resume(returning: .failed)
                }
            }
        }
    }

    /// iOS asks the person before deleting, and throws if they say no.
    static func delete(_ ids: [String]) async throws {
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.deleteAssets(assets) }
    }

    // MARK: Already looked at

    /// Change the number when the reader learns something new, to look again.
    private static let notes = URL.applicationSupportDirectory.appending(path: "not-tweets-1.json")

    /// The ones with no tweet in them, so the next search skips them.
    static func withoutTweet() -> Set<String> {
        guard FileManager.default.fileExists(atPath: notes.path) else { return [] }
        do {
            return try JSONDecoder().decode(Set<String>.self, from: Data(contentsOf: notes))
        } catch {
            print("Screenshots: the list of the ones already looked at can't be read, starting over: \(error)")
            return []
        }
    }

    static func remember(withoutTweet ids: Set<String>) {
        do {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(ids).write(to: notes, options: .atomic)
        } catch {
            print("Screenshots: the list of the ones already looked at can't be saved: \(error)")
        }
    }
}
