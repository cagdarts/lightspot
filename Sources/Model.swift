import AppKit

enum ItemKind { case app, setting, calc }

final class Item {
    let kind: ItemKind
    let name: String
    let subtitle: String
    let key: String            // stable id for usage memory (path / settings id)
    let url: URL
    let terms: [String]        // folded search terms; terms[0] is the display name
    var value: String = ""     // calc result

    init(kind: ItemKind, name: String, subtitle: String, key: String, url: URL, extra: [String] = []) {
        self.kind = kind
        self.name = name
        self.subtitle = subtitle
        self.key = key
        self.url = url
        var t = [fold(name)]
        for e in extra { let f = fold(e); if !t.contains(f) { t.append(f) } }
        self.terms = t
    }
}

/// Screenshot mode: fixed demo apps, usage memory neither read nor written.
let demoMode = CommandLine.arguments.contains("--demo")

@inline(__always)
func fold(_ s: String) -> String {
    s.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
}

// MARK: - Usage memory (tiny JSON file)

final class Usage {
    private(set) var counts: [String: Int] = [:]
    private(set) var picks: [String: String] = [:]   // folded query -> key
    private let file: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("LightSpot", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appendingPathComponent("usage.json")
        if demoMode { return }
        if let d = try? Data(contentsOf: file),
           let s = try? JSONDecoder().decode(Stored.self, from: d) {
            counts = s.counts; picks = s.picks
        }
    }

    func record(_ key: String, query: String) {
        counts[key, default: 0] += 1
        let q = fold(query.trimmingCharacters(in: .whitespaces))
        if !q.isEmpty { picks[q] = key }
        if picks.count > 500 { picks.removeAll() }   // never grow unbounded
        if demoMode { return }
        let s = Stored(counts: counts, picks: picks)
        let f = file
        DispatchQueue.global(qos: .utility).async {
            if let d = try? JSONEncoder().encode(s) { try? d.write(to: f, options: .atomic) }
        }
    }

    private struct Stored: Codable { var counts: [String: Int]; var picks: [String: String] }
}
