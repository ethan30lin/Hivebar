// ConfigStore — JSON persistence at ~/Library/Application Support/Hivebar/config.json

import Foundation

public final class ConfigStore {
    public static let shared = ConfigStore()

    public private(set) var config: AppConfig

    private let fileURL: URL

    public init(directory: URL? = nil) {
        let dir = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Hivebar", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("config.json")

        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(AppConfig.self, from: data) {
            self.config = decoded
        } else {
            self.config = .default
        }
    }

    public func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(config) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    public func update(_ mutate: (inout AppConfig) -> Void) {
        mutate(&config)
        save()
    }

    public var fileURLForUser: URL { fileURL }
}
