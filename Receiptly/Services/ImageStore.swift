import UIKit

/// Persists receipt images as JPEG files on disk and returns a filename to store
/// in Core Data. Keeping image bytes out of the database keeps the store small
/// and fetches fast.
protocol ImageStoring {
    /// Saves the image and returns the filename to persist. Throws on write failure.
    func save(_ image: UIImage, id: UUID) throws -> String
    func loadImage(filename: String) -> UIImage?
    func deleteImage(filename: String)
}

final class ImageStore: ImageStoring {
    enum ImageStoreError: Error {
        case couldNotEncodeJPEG
    }

    private let directory: URL
    private let fileManager: FileManager
    private let jpegQuality: CGFloat

    /// - Parameter directory: defaults to `Documents/receipts`. Tests pass a temp dir.
    init(
        directory: URL? = nil,
        fileManager: FileManager = .default,
        jpegQuality: CGFloat = 0.8
    ) {
        self.fileManager = fileManager
        self.jpegQuality = jpegQuality
        if let directory {
            self.directory = directory
        } else {
            let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.directory = docs.appendingPathComponent("receipts", isDirectory: true)
        }
        try? fileManager.createDirectory(at: self.directory, withIntermediateDirectories: true)
    }

    func save(_ image: UIImage, id: UUID) throws -> String {
        guard let data = image.jpegData(compressionQuality: jpegQuality) else {
            throw ImageStoreError.couldNotEncodeJPEG
        }
        let filename = "\(id.uuidString).jpg"
        try data.write(to: directory.appendingPathComponent(filename), options: .atomic)
        return filename
    }

    func loadImage(filename: String) -> UIImage? {
        let url = directory.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func deleteImage(filename: String) {
        let url = directory.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }
}
