import Foundation
import ImageIO
import UniformTypeIdentifiers

protocol PlantFilesProtocol: Sendable {
    func load() async throws -> [Plant]
    func save(_ plants: [Plant], revision: Int) async throws
    func savePhoto(_ data: Data) async throws -> String
    func photo(named name: String) async throws -> Data?
    func importPhoto(named name: String) async throws
    func removePhotos(except names: Set<String>) async throws
    func clear() async throws
}

actor PlantFiles: PlantFilesProtocol {
    private let folder: URL
    private let legacyFolder: URL?
    private var active = true
    private var latestRevision = 0

    init(folder: URL, legacyFolder: URL? = nil) {
        self.folder = folder
        self.legacyFolder = legacyFolder
    }

    private var snapshot: URL { folder.appendingPathComponent("plants.json") }
    private var photos: URL { folder.appendingPathComponent("Photos", isDirectory: true) }

    func load() throws -> [Plant] {
        try checkActive()
        guard FileManager.default.fileExists(atPath: snapshot.path) else { return [] }
        return try JSONDecoder().decode([Plant].self, from: Data(contentsOf: snapshot))
    }

    func save(_ plants: [Plant], revision: Int) throws {
        try checkActive()
        guard revision > latestRevision else { return }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(plants).write(to: snapshot, options: [.atomic, .completeFileProtection])
        latestRevision = revision
    }

    func savePhoto(_ data: Data) throws -> String {
        try checkActive()
        let name = UUID().uuidString + ".jpg"
        try FileManager.default.createDirectory(at: photos, withIntermediateDirectories: true)
        try data.write(to: photos.appendingPathComponent(name), options: [.atomic, .completeFileProtection])
        return name
    }

    func photo(named name: String) throws -> Data? {
        try checkActive()
        guard let url = photoURL(name), FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }

    func importPhoto(named name: String) throws {
        try checkActive()
        guard let legacyFolder, let destination = photoURL(name) else { return }
        let source = legacyFolder.appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: source.path) else { return }
        if !FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.createDirectory(at: photos, withIntermediateDirectories: true)
            let data = try PhotoProcessor.thumbnail(from: source)
            try data.write(to: destination, options: [.atomic, .completeFileProtection])
        }
        try FileManager.default.removeItem(at: source)
    }

    func removePhotos(except names: Set<String>) throws {
        try checkActive()
        guard FileManager.default.fileExists(atPath: photos.path) else { return }
        for file in try FileManager.default.contentsOfDirectory(at: photos, includingPropertiesForKeys: nil)
        where !names.contains(file.lastPathComponent) && photoURL(file.lastPathComponent) != nil {
            try FileManager.default.removeItem(at: file)
        }
    }

    func clear() throws {
        active = false
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
    }

    private func photoURL(_ name: String) -> URL? {
        guard name.hasSuffix(".jpg"), UUID(uuidString: String(name.dropLast(4))) != nil else { return nil }
        return photos.appendingPathComponent(name)
    }

    private func checkActive() throws {
        guard active else { throw CancellationError() }
    }
}

enum PhotoProcessor {
    @concurrent
    static func prepare(file: URL) async throws -> Data {
        try Task.checkCancellation()
        let data = try thumbnail(from: file)
        try Task.checkCancellation()
        return data
    }

    static func thumbnail(from file: URL) throws -> Data {
        guard let source = CGImageSourceCreateWithURL(file as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1_600,
                kCGImageSourceShouldCacheImmediately: true
              ] as CFDictionary) else { throw AppError.validation("Не удалось прочитать фотографию.") }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw AppError.storage }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw AppError.storage }
        return output as Data
    }
}
