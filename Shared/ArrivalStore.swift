import Foundation

/// What the medium and large widgets show; chosen in the app.
enum WidgetView: String, Codable, CaseIterable {
    case progress
    case details
}

enum ArrivalStore {
    static let fileURL: URL = {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home)
            .appendingPathComponent("Library/Application Support/ILR Countdown/arrival.json")
    }()

    struct Settings: Codable {
        let arrival: Date
        /// Missing in files saved before the optimistic path existed; it then starts on arrival.
        var optimisticStart: Date?
        /// Missing means shown.
        var showsOptimistic: Bool?
        /// Missing means `.progress`.
        var view: WidgetView?
    }

    static func load() -> Settings? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(Settings.self, from: data)
    }

    static func save(_ settings: Settings) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(settings).write(to: fileURL, options: .atomic)
    }
}
