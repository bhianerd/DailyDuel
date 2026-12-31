import Foundation

var checks = 0
func expect(_ condition: Bool, line: Int = #line) {
    precondition(condition, "Failed at line \(line)")
    checks += 1
}

let namespace = "DailyDuel-tests-" + UUID().uuidString
let store = UserDefaults(suiteName: namespace)!
defer { store.removePersistentDomain(forName: namespace) }

for index in Puzzle.all.indices {
    let match = Match(day: 21000 + index)
    let puzzle = match.puzzle
    expect(match.index == index)
    var duel = Duel(puzzle)
    duel.attack(.luster)
    expect(!duel.canUndo)
    duel.attack(.luster, puzzle.foes[0])
    expect(duel.canUndo)
    expect(!duel.field.canCast(.fissure) && !duel.field.canCast(.smash))
    duel.undo()
    expect(duel.attempts == 2 && duel.field == Field(puzzle))
    switch index {
    case 0:
        duel.cast(.fissure)
        duel.attack(.raider, .alex)
        duel.attack(.luster, .alex)
        expect(duel.field.over && !duel.field.won && duel.field.life == 2200)
        duel.restart(puzzle)
        duel.cast(.fissure)
        expect(duel.field.foes == [.alex])
        duel.cast(.rush, on: Target(.raider))
        duel.attack(.raider, .alex)
        expect(duel.field.enemy == 1900 && duel.field.foes.isEmpty)
        duel.attack(.raider)
        expect(duel.field.enemy == 1900)
        duel.attack(.luster)
    case 1:
        duel.cast(.smash)
        duel.cast(.fissure)
        duel.attack(.luster, .raider)
        duel.attack(.alex)
        expect(duel.field.enemy == 200 && duel.field.over)
        duel.restart(puzzle)
        duel.cast(.fissure)
        duel.cast(.smash)
        expect(duel.field.foes == [.ox])
        duel.attack(.alex, .ox)
        duel.attack(.luster)
    default:
        duel.attack(.luster, .alex)
        duel.attack(.raider, .ox)
        expect(duel.field.over && !duel.field.won)
        duel.restart(puzzle)
        duel.attack(.luster, .ox)
        expect(duel.field.canCast(.rush))
        duel.cast(.rush, on: Target(.raider))
        duel.attack(.raider, .alex)
    }
    expect(duel.field.over && duel.field.won && duel.score == 3)
    duel.save(match, to: store)
    let saved = Duel.load(match, from: store)
    expect(saved.field == duel.field && saved.score == 3)
    duel.restart(puzzle)
    expect(duel.score == 3 && duel.field == Field(puzzle))
    for score in [nil, 1, 3, 4] as [Int?] {
        let card = Challenge(match, score: score)
        expect(Challenge(url: card.url) == card)
        expect(!card.url.absoluteString.contains("attack"))
    }
    expect(Challenge(match, score: 3).comparison(saved.score)?.hasPrefix("Tie") == true)
    expect(Challenge(match, score: 4).comparison(saved.score)?.hasPrefix("You win") == true)
    expect(Challenge(match, score: 1).comparison(saved.score)?.hasPrefix("Friend wins") == true)
}
let midnight = Date(timeIntervalSince1970: 21000 * 86400)
expect(Match.today(midnight).index == 0 && Match.today(midnight.addingTimeInterval(-1)).index == 2)
expect(Duel.load(Match(day: 21003), from: store).score == nil)
let base = Challenge(Match(day: 21000)).url.absoluteString
expect(base == "https://dailyduel.example/v2/21000/0")
for suffix in ["?tries=-1", "?tries=0", "?tries=3&move=fox", "0", "?tries=abc"] {
    expect(Challenge(url: URL(string: base + suffix)!) == nil)
}
for value in [nil, 1, 2, 999999] as [Int?] {
    let link = TournamentLink(score: value)
    expect(TournamentLink(url: link.url) == link)
    expect(Challenge(url: link.url) == nil)
}
for suffix in ["#tries=0", "#tries=-1", "#tries=1000000", "#tries=1&move=gift", "?tries=1", "other/"] {
    expect(TournamentLink(url: URL(string: TournamentLink.page.absoluteString + suffix)!) == nil)
}
expect(TournamentLink(url: URL(string: "https://example.org/DailyDuel/#tries=1")!) == nil)
print("\(checks) checks passed")
