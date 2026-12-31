import Foundation

var checks = 0
func expect(_ condition: Bool, line: Int = #line) {
    precondition(condition, "Failed at line \(line)")
    checks += 1
}

for first in [Unit.fox, .kite] {
    let second: Unit = first == .fox ? .kite : .fox
    var duel = Duel()
    duel.restart()
    duel.attack(.sentinel)
    expect(!duel.canUndo && duel.attempts == 1)
    duel.recall(.sentinel)
    duel.recall(first)
    expect(duel.field.ready.count == 2)
    duel.attack(first)
    duel.attack(first)
    expect(duel.field.enemy == second.power && !duel.field.over)
    duel.attack(second)
    expect(duel.field.won && duel.field.over && duel.field.life == 2400)
    duel.undo()
    expect(duel.field.ready == [second])
    duel.undo()
    duel.undo()
    expect(duel.field == Field())
    duel.attack(first)
    expect(duel.field.life == 2400 - (1800 - first.power))
    duel.recall(.sentinel)
    duel.attack(second)
    expect(duel.field.over && !duel.field.won && duel.field.enemy == first.power)
    duel.restart()
    expect(duel.attempts == 2 && duel.field == Field() && !duel.canUndo)
    duel.recall(first)
    duel.attack(second)
    expect(duel.field.over && !duel.field.won)
    duel.undo()
    expect(duel.field.present == [.sentinel, second])
    duel.undo()
    duel.attack(first)
    duel.attack(second)
    expect(duel.field.over && !duel.field.won && duel.field.life == 1200)
}
for challenge in [Challenge(), Challenge(score: 1), Challenge(score: 3)] {
    expect(Challenge(url: challenge.url) == challenge)
}
expect(Challenge(score: 3).url.absoluteString == "https://dailyduel.example/duel/1?tries=3")
for suffix in ["?tries=-1", "?tries=0", "?tries=3&move=fox", "0", "?tries=abc"] {
    expect(Challenge(url: URL(string: Challenge.base.absoluteString + suffix)!) == nil)
}
print("\(checks) checks passed")
