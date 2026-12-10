import Foundation

/// Tiny safe arithmetic evaluator: + - * / % ^ ( ), unary minus, x/× ÷ aliases.
/// (NSExpression throws uncatchable ObjC exceptions on bad input, so we don't use it.)
enum Calc {
    static func evaluate(_ input: String) -> Double? {
        let s = input.replacingOccurrences(of: " ", with: "")
        guard !s.isEmpty, s.contains(where: { $0.isNumber }) else { return nil }
        // must contain an operator, otherwise "42" alone is not a calculation
        guard s.dropFirst().contains(where: { "+-*/%^x×÷(".contains($0) }) else { return nil }
        let allowed = Set("0123456789.,+-*/%^()x×÷")
        guard s.allSatisfy({ allowed.contains($0) }) else { return nil }
        var p = Parser(Array(s.replacingOccurrences(of: ",", with: ".")))
        guard let v = p.expr(), p.i == p.c.count, v.isFinite else { return nil }
        return v
    }

    static func format(_ v: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 10
        f.usesGroupingSeparator = false
        if abs(v) >= 1e15 || (abs(v) < 1e-9 && v != 0) { f.numberStyle = .scientific }
        return f.string(from: NSNumber(value: v)) ?? String(v)
    }

    static func plain(_ v: Double) -> String {
        if v == v.rounded() && abs(v) < 1e15 { return String(Int64(v)) }
        return String(v)
    }

    private struct Parser {
        let c: [Character]; var i = 0
        init(_ c: [Character]) { self.c = c }

        mutating func peek() -> Character? { i < c.count ? c[i] : nil }

        mutating func expr() -> Double? {
            guard var v = term() else { return nil }
            while let ch = peek(), ch == "+" || ch == "-" {
                i += 1
                guard let r = term() else { return nil }
                v = ch == "+" ? v + r : v - r
            }
            return v
        }
        mutating func term() -> Double? {
            guard var v = power() else { return nil }
            while let ch = peek(), "*/%x×÷".contains(ch) {
                i += 1
                guard let r = power() else { return nil }
                switch ch {
                case "/", "÷": v /= r
                case "%": v = v.truncatingRemainder(dividingBy: r)
                default: v *= r
                }
            }
            return v
        }
        mutating func power() -> Double? {
            guard let b = unary() else { return nil }
            if peek() == "^" {
                i += 1
                guard let e = power() else { return nil }   // right-assoc
                return pow(b, e)
            }
            return b
        }
        mutating func unary() -> Double? {
            if peek() == "-" { i += 1; return unary().map { -$0 } }
            if peek() == "+" { i += 1; return unary() }
            return atom()
        }
        mutating func atom() -> Double? {
            if peek() == "(" {
                i += 1
                let v = expr()
                guard peek() == ")" else { return nil }
                i += 1
                return v
            }
            let start = i
            while let ch = peek(), ch.isNumber || ch == "." { i += 1 }
            guard i > start else { return nil }
            return Double(String(c[start..<i]))
        }
    }
}
