import Foundation

// App Group shared between TDGServices and TDGServicesWidget.
// External services (note-extractor etc.) write to ~/.tdg-services/status/ — the main app
// mirrors that into the group container so the sandboxed widget can read it.
private let kAppGroup = "XCB4X8L55L.com.tdgendor.tdg-services"

struct ServiceStatus: Codable, Identifiable {
    let name: String
    let status: String       // "ok" | "error" | "running" | "never"
    let last_run: String?
    let last_error: String?
    let run_count: Int?
    let updated_at: String?

    var id: String { name }

    var lastRunDate: Date? {
        guard let str = last_run else { return nil }
        return ISO8601DateFormatter().date(from: str)
    }

    // MARK: - Directories

    /// App Group container — readable by both app and sandboxed widget.
    static var groupStatusDir: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: kAppGroup)?
            .appendingPathComponent("status")
    }

    /// Fallback: ~/.tdg-services/status/ (where external services write directly).
    static var homeStatusDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".tdg-services/status")
    }

    // MARK: - Load

    static func loadAll() -> [ServiceStatus] {
        // Prefer group container (accessible from sandbox); fall back to home dir.
        let dir = groupStatusDir ?? homeStatusDir

        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: nil
        ).filter({ $0.pathExtension == "json" })
            .sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
        else { return [] }

        return urls.compactMap { url in
            guard let data = try? Data(contentsOf: url),
                  let status = try? JSONDecoder().decode(ServiceStatus.self, from: data)
            else { return nil }
            return status
        }
    }

    // MARK: - Sync (called by main app to mirror home dir → group container)

    /// Non-sandboxed apps can't use containerURL(), so we construct the path directly.
    static var hardcodedGroupStatusDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Group Containers/\(kAppGroup)/status")
    }

    static func syncToGroupContainer() {
        let dest = groupStatusDir ?? hardcodedGroupStatusDir
        try? FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)

        let src = homeStatusDir
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: src, includingPropertiesForKeys: nil
        ).filter({ $0.pathExtension == "json" }) else { return }

        for file in files {
            let target = dest.appendingPathComponent(file.lastPathComponent)
            try? FileManager.default.removeItem(at: target)
            try? FileManager.default.copyItem(at: file, to: target)
        }
    }
}
