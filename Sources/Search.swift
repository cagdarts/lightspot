import Foundation

enum Search {
    /// Returns a match score for a folded query against a folded term, or nil.
    static func score(_ q: [Character], _ term: String) -> Int? {
        let t = Array(term)
        if q.count > t.count { return nil }
        if t.count == q.count && t.elementsEqual(q) { return 1000 }
        if t.starts(with: q) { return 900 - min(t.count - q.count, 50) }

        // word starts: "code" in "visual studio code", "-" / "." / " " separators
        var wordStarts: [Int] = [0]
        for i in 1..<t.count where isSep(t[i - 1]) && !isSep(t[i]) { wordStarts.append(i) }
        // camel-case boundaries in display names are already lost by folding; fine.
        for s in wordStarts.dropFirst() where t.count - s >= q.count {
            if t[s..<(s + q.count)].elementsEqual(q) { return 800 - s }
        }
        // initials: "vsc" -> Visual Studio Code
        if q.count >= 2 && q.count <= wordStarts.count {
            var ok = true
            for (i, c) in q.enumerated() where t[wordStarts[i]] != c { ok = false; break }
            if ok { return 750 }
        }
        // substring
        if let r = term.range(of: String(q)) {
            return 600 - term.distance(from: term.startIndex, to: r.lowerBound)
        }
        // subsequence fuzzy, rewards compact matches
        var qi = 0, first = -1, last = -1, gaps = 0
        for (i, c) in t.enumerated() where qi < q.count {
            if c == q[qi] {
                if first < 0 { first = i } else if i != last + 1 { gaps += 1 }
                last = i; qi += 1
            }
        }
        guard qi == q.count, q.count >= 2 else { return nil }
        return max(100, 400 - gaps * 40 - first * 5)
    }

    @inline(__always) private static func isSep(_ c: Character) -> Bool {
        c == " " || c == "-" || c == "." || c == "_" || c == "&"
    }

    static func run(_ query: String, items: [Item], usage: Usage, limit: Int) -> [Item] {
        let fq = fold(query.trimmingCharacters(in: .whitespaces))
        guard !fq.isEmpty else { return [] }
        let q = Array(fq)
        let picked = usage.picks[fq]
        var scored: [(Int, Item)] = []
        scored.reserveCapacity(64)
        for it in items {
            var best = -1
            for (i, term) in it.terms.enumerated() {
                if let s = score(q, term) { best = max(best, i == 0 ? s : s - 60) }
            }
            guard best >= 0 else { continue }
            let n = usage.counts[it.key] ?? 0
            if n > 0 { best += min(180, Int(40 * log2(Double(n + 1)))) }
            if picked == it.key { best += 500 }
            if it.kind == .setting { best -= 30 }   // apps win ties
            scored.append((best, it))
        }
        scored.sort { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1.name.count < $1.1.name.count }
        return scored.prefix(limit).map { $0.1 }
    }
}
