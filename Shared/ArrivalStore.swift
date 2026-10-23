import Foundation

enum ArrivalStore {
    static let fileURL: URL = {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home)
            .appendingPathComponent("Library/Application Support/ILR Countdown/arrival.json")
    }()

    private struct Settings: Codable {
        let arrival: Date
    }

    static func load() -> Date? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(Settings.self, from: data).arrival
    }

    static func save(_ arrival: Date) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(Settings(arrival: arrival)).write(to: fileURL, options: .atomic)
    }
}
