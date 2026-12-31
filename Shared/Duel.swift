import Foundation

enum Unit: String, CaseIterable, Hashable {
    case sentinel = "Tide Guard", fox = "Ember Fox", kite = "Sun Kite"
    var power: Int {
        switch self {
        case .sentinel: return 1800
        case .fox: return 1600
        case .kite: return 800
        }
    }
}

struct Field: Equatable {
    var enemy = 2400
    var life = 2400
    var present = Set(Unit.allCases)
    var spent = Set<Unit>()
    var returned: Unit?
    var log = "Clear the guard or choose an attacker."
    var ready: Set<Unit> { present.subtracting(spent).subtracting([.sentinel]) }
    var won: Bool { enemy == 0 }
    var over: Bool { won || life == 0 || ready.isEmpty }
}

struct Duel {
    private(set) var field = Field()
    private(set) var attempts = 1
    private var history = [Field]()
    var canUndo: Bool { !history.isEmpty }

    mutating func recall(_ target: Unit) {
        guard !field.over, field.returned == nil, field.present.contains(target) else { return }
        history.append(field)
        field.returned = target
        field.present.remove(target)
        field.log = "\(target.rawValue) returned to hand."
    }

    mutating func attack(_ unit: Unit) {
        guard !field.over, field.ready.contains(unit) else { return }
        history.append(field)
        field.spent.insert(unit)
        if field.present.contains(.sentinel) {
            // Both attackers in this puzzle lose a battle with Tide Guard.
            let damage = Unit.sentinel.power - unit.power
            field.life -= damage
            field.present.remove(unit)
            field.log = "\(unit.rawValue) fell. You lost \(damage) LP."
        } else {
            field.enemy -= unit.power
            field.log = "\(unit.rawValue) dealt \(unit.power) damage."
        }
    }

    mutating func undo() {
        if let previous = history.popLast() { field = previous }
    }

    mutating func restart() {
        if canUndo { attempts += 1 }
        field = Field()
        history.removeAll()
    }
}

struct Challenge: Equatable {
    static let title = "Break the Tide"
    static let base = URL(string: "https://dailyduel.example/duel/1")!
    let score: Int?
    init(score: Int? = nil) { self.score = score }
    var url: URL {
        guard let score else { return Self.base }
        return Self.base.appending(queryItems: [URLQueryItem(name: "tries", value: String(score))])
    }
    init?(url: URL) {
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let items = parts.queryItems
        parts.query = nil
        guard parts.url == Self.base else { return nil }
        if let items {
            guard items.count == 1, items[0].name == "tries",
                  let value = Int(items[0].value ?? ""), value > 0 else { return nil }
            score = value
        } else { score = nil }
    }
    var caption: String {
        guard let score else { return "Can you win in one turn?" }
        return "Solved in \(score) \(score == 1 ? "try" : "tries"). Your turn!"
    }
}
