import Foundation

enum Monster: String, Codable, CaseIterable {
    case ox = "Battle Ox", elf = "Mystical Elf", raider = "Vorse Raider"
    case alex = "Alexandrite Dragon", luster = "Luster Dragon"
    var stats: (atk: Int, def: Int) {
        switch self {
        case .ox: return (1700, 1000)
        case .elf: return (800, 2000)
        case .raider: return (1900, 1200)
        case .alex: return (2000, 100)
        case .luster: return (1900, 1600)
        }
    }
}

enum Spell: String, Codable {
    case rush = "Rush Recklessly", fissure = "Fissure", smash = "Smashing Ground"
    var effect: String {
        switch self {
        case .rush: return "+700 ATK to one monster this turn"
        case .fissure: return "Destroy the foe with least ATK"
        case .smash: return "Destroy the foe with most DEF"
        }
    }
}

struct Puzzle: Equatable {
    let title: String
    let foes: [Monster]
    let allies: [Monster]
    let spells: [Spell]
    let lp: Int
    let hint: String

    static let all = [
        Puzzle(title: "Over the Line", foes: [.ox, .alex], allies: [.raider, .luster],
               spells: [.fissure, .rush], lp: 2500,
               hint: "Fissure leaves a 2,000 ATK monster. Save one attack for an empty field."),
        Puzzle(title: "Fault Lines", foes: [.elf, .ox, .raider], allies: [.alex, .luster],
               spells: [.smash, .fissure], lp: 2200,
               hint: "Mystical Elf has both the least ATK and the most DEF. Which second monster must fall?"),
        Puzzle(title: "Split Decision", foes: [.alex, .ox], allies: [.luster, .raider],
               spells: [.rush], lp: 800,
               hint: "Pair the boosted attacker with the bigger threat. Battle damage adds up.")
    ]
}

struct Match: Equatable {
    let day: Int
    static func today(_ date: Date = Date()) -> Match {
        Match(day: Int(floor(date.timeIntervalSince1970 / 86400)))
    }
    var index: Int { day % Puzzle.all.count }
    var puzzle: Puzzle { Puzzle.all[index] }
    var date: String { String(ISO8601DateFormatter().string(from: Date(timeIntervalSince1970: Double(day)*86400)).prefix(10)) }
    var key: String { "daily.v2.\(day).\(index)" }
}

struct Challenge: Equatable {
    let match: Match
    let score: Int?
    init(_ match: Match, score: Int? = nil) {
        self.match = match
        self.score = score
    }
    var url: URL {
        let base = URL(string: "https://dailyduel.example/v2/\(match.day)/\(match.index)")!
        guard let score else { return base }
        return base.appending(queryItems: [URLQueryItem(name: "tries", value: String(score))])
    }
    init?(url: URL) {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              url.pathComponents.count == 4, let day = Int(url.pathComponents[2]),
              (0...100000).contains(day) else { return nil }
        let tries = parts.queryItems?.first?.value.flatMap(Int.init)
        guard (1...999999).contains(tries ?? 1) else { return nil }
        self.init(Match(day: day), score: tries)
        guard self.url.absoluteString == url.absoluteString else { return nil }
    }
    var caption: String {
        guard let score else { return "Can you win this turn?" }
        return "Solved in \(score) \(score == 1 ? "try" : "tries"). Your turn!"
    }
    func comparison(_ mine: Int?) -> String? {
        guard let score else { return nil }
        guard let mine else { return "Friend • \(score) \(score == 1 ? "try" : "tries")  /  Solve to compare" }
        let result = score == mine ? "Tie" : (mine < score ? "You win" : "Friend wins")
        return "\(result)  •  You \(mine)  /  Friend \(score)"
    }
}

struct Target: Codable, Equatable {
    let monster: Monster
    let rival: Bool
    init(_ monster: Monster, _ rival: Bool = false) {
        self.monster = monster
        self.rival = rival
    }
}

struct Field: Codable, Equatable {
    var foes: [Monster]
    var allies: [Monster]
    var hand: [Spell]
    var enemy: Int
    var life = 2400
    var spent: [Monster] = []
    var boosted: Target?
    var log = "Cast a spell or tap an ally to attack."
    init(_ puzzle: Puzzle) {
        foes = puzzle.foes
        allies = puzzle.allies
        hand = puzzle.spells
        enemy = puzzle.lp
    }
    var won: Bool { enemy == 0 }
    var ready: [Monster] { allies.filter { !spent.contains($0) } }
    var over: Bool { won || life == 0 || ready.isEmpty }
    func power(_ target: Target) -> Int { target.monster.stats.atk + (boosted == target ? 700 : 0) }
    func canCast(_ spell: Spell) -> Bool {
        !over && hand.contains(spell) && (spell == .rush || (spent.isEmpty && !foes.isEmpty))
    }
}

struct Duel: Codable {
    private(set) var field: Field
    private(set) var attempts = 1
    private(set) var score: Int?
    private var history = [Field]()
    init(_ puzzle: Puzzle) { field = Field(puzzle) }
    var canUndo: Bool { !history.isEmpty && !field.won }

    mutating func cast(_ spell: Spell, on target: Target? = nil) {
        guard field.canCast(spell) else { return }
        var next = field
        if spell == .rush {
            guard let target, (target.rival ? field.foes : field.allies).contains(target.monster) else { return }
            next.boosted = target
            next.log = "\(target.monster.rawValue) gained 700 ATK."
        } else {
            // These boards have no ties for either removal effect.
            let victim = spell == .smash
                ? field.foes.max { $0.stats.def < $1.stats.def }
                : field.foes.min { field.power(Target($0, true)) < field.power(Target($1, true)) }
            guard let victim else { return }
            next.foes.removeAll { $0 == victim }
            next.log = "\(victim.rawValue) destroyed."
        }
        next.hand.removeAll { $0 == spell }
        history.append(field)
        field = next
    }

    mutating func attack(_ unit: Monster, _ foe: Monster? = nil) {
        guard !field.over, field.ready.contains(unit),
              foe.map(field.foes.contains) ?? field.foes.isEmpty else { return }
        history.append(field)
        field.spent.append(unit)
        let delta = field.power(Target(unit)) - (foe.map { field.power(Target($0, true)) } ?? 0)
        if let foe, delta >= 0 { field.foes.removeAll { $0 == foe } }
        if delta <= 0 { field.allies.removeAll { $0 == unit } }
        field.enemy = max(0, field.enemy - max(0, delta))
        field.life = max(0, field.life + min(0, delta))
        field.log = delta == 0 ? "Both monsters fell." : (delta > 0 ? "Rival lost \(delta) LP." : "You lost \(-delta) LP.")
        if field.won && score == nil { score = attempts }
    }

    mutating func undo() {
        guard canUndo, let previous = history.popLast() else { return }
        field = previous
        attempts += 1
    }

    mutating func restart(_ puzzle: Puzzle) {
        let count = attempts + (history.isEmpty ? 0 : 1)
        let first = score
        self = Duel(puzzle)
        attempts = count
        score = first
    }

    func save(_ match: Match, to store: UserDefaults = .standard) {
        store.set(try? JSONEncoder().encode(self), forKey: match.key)
    }
    static func load(_ match: Match, from store: UserDefaults = .standard) -> Duel {
        guard let data = store.data(forKey: match.key),
              let value = try? JSONDecoder().decode(Duel.self, from: data) else { return Duel(match.puzzle) }
        return value
    }
}

/// Permanent URL for Round 10, Duel 1 of the 100th YCS. Only a score may travel with it.
struct TournamentLink: Equatable {
    static let page = URL(string: "https://bhianerd.github.io/DailyDuel/")!
    var score: Int?
    init(score: Int? = nil) { self.score = score }
    var url: URL {
        guard let score else { return Self.page }
        var parts = URLComponents(url: Self.page, resolvingAgainstBaseURL: false)!
        parts.fragment = "tries=\(score)"
        return parts.url!
    }

    init?(url: URL) {
        if url == Self.page { self.init(); return }
        guard let fragment = url.fragment, fragment.hasPrefix("tries="),
              let value = Int(fragment.dropFirst(6)), (1...999999).contains(value) else { return nil }
        self.init(score: value)
        guard url.absoluteString == self.url.absoluteString else { return nil }
    }

    var caption: String {
        guard let score else { return "Both players have 1,600 LP. Can you win this turn?" }
        return "Solved in \(score) \(score == 1 ? "try" : "tries"). Your turn!"
    }
}
