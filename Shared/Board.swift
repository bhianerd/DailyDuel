import SwiftUI

struct Board: View {
    @ObservedObject var game: Game
    @State private var casting = false
    @State private var selected: Monster?
    @State private var hint = false
    @State private var inspecting: Monster?
    private var field: Field { game.duel.field }
    private var puzzle: Puzzle { game.puzzle }

    var body: some View {
        VStack(spacing: 8) {
            header
            if let comparison = game.incoming?.comparison(game.duel.score) {
                Text(comparison).font(.duel(14))
            }
            life(true)
            mat
            life(false)
            action
            if !field.over && !field.hand.isEmpty { hand }
            controls
            if game.practice == nil, let score = game.duel.score {
                Text("First solve • \(score) \(score == 1 ? "try" : "tries")").font(.duel(14))
                if let insert = game.insert {
                    Button("Share result in Messages") { insert(Challenge(game.match, score: score)) }
                        .buttonStyle(DuelButton())
                }
            }
        }.padding(.horizontal, 8).padding(.vertical, 8)
        .foregroundStyle(.white).buttonStyle(.plain)
        .alert("Hint", isPresented: $hint) { Button("Got it") {} } message: { Text(puzzle.hint) }
        .overlay {
            if let unit = inspecting {
                Button { inspecting = nil } label: {
                    VStack(spacing: 12) {
                        Art(unit.tile).frame(maxWidth: 228).clipShape(.rect(cornerRadius: 6))
                        Text(unit.rawValue).font(.duel(23, .heavy))
                        Text("\(unit.stats.atk) base ATK   /   \(unit.stats.def) DEF").font(.duel(16))
                        Text("Tap to close").font(.duel(14)).opacity(0.7)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.midnight.opacity(0.96))
                }
            }
        }
    }

    var header: some View {
        HStack(spacing: 8) {
            Button { game.start(open: false) } label: {
                Image(systemName: "chevron.left").frame(width: 40, height: 40)
                    .overlay(Circle().stroke(.white.opacity(0.28)))
            }.accessibilityLabel("Challenges")
            VStack(alignment: .leading, spacing: 0) {
                Text(game.practice == nil ? game.match.date + " UTC" : "PRACTICE")
                    .font(.duel(10)).tracking(1.2).opacity(0.75)
                Text(puzzle.title).font(.duel(20, .heavy)).lineLimit(1).minimumScaleFactor(0.75)
            }
            Spacer()
            Text("Try \(game.duel.attempts)").font(.duel(13)).padding(.horizontal, 12)
                .frame(height: 32).overlay(Capsule().stroke(.white.opacity(0.35)))
        }.padding(.horizontal, 4)
    }

    func life(_ rival: Bool) -> some View {
        let value = rival ? field.enemy : field.life
        let color: Color = rival ? .rose : .sky
        let fraction = Double(value) / Double(rival ? puzzle.lp : 2400)
        return HStack(spacing: 8) {
            Image(systemName: "heart.fill").foregroundStyle(color)
            Text(rival ? "Rival" : "You").font(.duel(16, .heavy))
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.15))
                    Capsule().fill(color).frame(width: g.size.width * fraction)
                }
            }.frame(height: 8)
            Text("\(value) LP").font(.duel(18, .heavy)).monospacedDigit()
        }.padding(.horizontal, 8).frame(height: 30)
    }

    var mat: some View {
        VStack(spacing: 6) {
            backRow(true)
            monsters(true)
            HStack(spacing: 8) {
                Rectangle().fill(.white.opacity(0.3)).frame(height: 1)
                Image(systemName: "diamond.fill").font(.system(size: 7))
                Text(field.over ? "TURN OVER" : field.spent.isEmpty ? "WIN THIS TURN" : "BATTLE PHASE")
                    .font(.duel(11, .heavy)).tracking(1.3).fixedSize()
                Image(systemName: "diamond.fill").font(.system(size: 7))
                Rectangle().fill(.white.opacity(0.3)).frame(height: 1)
            }.frame(height: 24).foregroundStyle(.white.opacity(0.9))
            monsters(false)
            backRow(false)
        }.padding(6)
        .background(LinearGradient(colors: [.rose.opacity(0.18), .midnight, .sky.opacity(0.2)],
                                   startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.18)))
    }

    func backRow(_ rival: Bool) -> some View {
        HStack(spacing: 4) {
            pile(rival ? "Deck" : "Extra")
            ForEach(0..<5, id: \.self) { position in
                empty(rival, symbol: position == 0 || position == 4 ? "diamond" : "sparkles")
            }
            pile(rival ? "Extra" : "Deck")
        }.frame(height: 56)
    }

    func pile(_ name: String, count: Int = 0) -> some View {
        VStack(spacing: 2) {
            if name == "Deck" {
                Art(8).frame(width: 28).padding(.vertical, 4)
                    .background(Color(red: 0.1, green: 0.12, blue: 0.32))
                    .clipShape(.rect(cornerRadius: 4))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(.white.opacity(0.55)))
            } else if name == "GY" {
                Text("\(count)").font(.duel(15, .heavy))
            } else {
                Image(systemName: name == "Extra" ? "square.stack" : "leaf")
                    .font(.system(size: 13))
            }
            Text(name).font(.duel(9))
        }.frame(width: 30).opacity(name == "Deck" || count > 0 ? 1 : 0.6)
    }

    func empty(_ rival: Bool, symbol: String) -> some View {
        let color: Color = rival ? .rose : .sky
        return RoundedRectangle(cornerRadius: 5).fill(.white.opacity(0.035))
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(color.opacity(0.45)))
            .overlay(Image(systemName: symbol).font(.system(size: 15)).opacity(0.23))
            .accessibilityHidden(true)
    }

    func monsters(_ rival: Bool) -> some View {
        let start = rival ? puzzle.foes : puzzle.allies
        let live = rival ? field.foes : field.allies
        let positions = start.count == 2 ? [1, 3] : [1, 2, 3]
        let lost = start.count - live.count + (rival ? 0 : puzzle.spells.count - field.hand.count)
        return HStack(spacing: 4) {
            pile(rival ? "GY" : "Field", count: rival ? lost : 0)
            ForEach(0..<5, id: \.self) { slot in
                if let i = positions.firstIndex(of: slot), start.indices.contains(i), live.contains(start[i]) {
                    card(Target(start[i], rival))
                } else {
                    empty(rival, symbol: "shield")
                }
            }
            pile(rival ? "Field" : "GY", count: rival ? 0 : lost)
        }.frame(height: 110)
    }

    func card(_ target: Target) -> some View {
        let unit = target.monster
        let rival = target.rival
        let active = casting || (rival ? selected != nil : selected == unit)
        let spent = !rival && field.spent.contains(unit)
        let color: Color = rival ? .rose : .sky
        return Button {
            if field.over { inspecting = unit }
            else if casting { game.duel.cast(.rush, on: target); clear() }
            else if rival, let selected { game.duel.attack(selected, unit); clear() }
            else if rival || spent { inspecting = unit }
            else { selected = selected == unit ? nil : unit }
        } label: {
            VStack(spacing: 1) {
                Text(unit.rawValue).font(.duel(10, .heavy)).lineLimit(2).minimumScaleFactor(0.72)
                    .multilineTextAlignment(.center).frame(height: 23)
                Color.clear.overlay { Art(unit.tile) }.aspectRatio(1, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 4))
                Text(spent ? "SPENT" : "\(field.power(target))").font(.duel(14, .heavy))
                    .foregroundStyle(field.boosted == target ? .yellow : .white)
                Text("DEF \(unit.stats.def)").font(.duel(9)).opacity(0.8)
            }.lineLimit(1).minimumScaleFactor(0.72).padding(3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.midnight).background(color)
                .overlay(color.opacity(0.08)).clipShape(.rect(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(active ? .yellow : color, lineWidth: active ? 3 : 1.5))
        }.frame(minWidth: 0, maxWidth: .infinity)
            .opacity(spent ? 0.6 : 1)
            .accessibilityIdentifier((rival ? "foe-" : "ally-") + unit.rawValue)
            .accessibilityLabel("\(unit.rawValue), \(field.power(target)) attack, \(unit.stats.def) defense")
            .contextMenu { Button("Inspect \(unit.rawValue)") { inspecting = unit } }
    }

    @ViewBuilder var action: some View {
        if field.over {
            VStack(spacing: 2) {
                Text(field.won ? "Victory in one turn!" : "Turn over • Try again").font(.duel(20, .heavy))
                Text(field.log).font(.duel(14))
            }
        } else if selected != nil && field.foes.isEmpty {
            Button("Attack directly") {
                if let selected { game.duel.attack(selected); clear() }
            }.accessibilityIdentifier("direct").font(.duel(16)).padding(.horizontal, 24)
                .frame(height: 40).background(Color.sky, in: Capsule())
        } else {
            Text(casting ? "Tap a monster to give it +700 ATK." : selected != nil ? "Tap a rival monster to battle." : field.log)
                .font(.duel(14)).multilineTextAlignment(.center).frame(minHeight: 24)
        }
    }

    var hand: some View {
        HStack(spacing: 12) {
            ForEach(field.hand, id: \.self) { spell in
                Button {
                    selected = nil
                    if spell == .rush { casting.toggle() }
                    else { game.duel.cast(spell); clear() }
                } label: {
                    VStack(spacing: 4) {
                        HStack(spacing: 3) {
                            Image(systemName: "sparkles").font(.system(size: 10))
                            Text(casting && spell == .rush ? "Cancel" : spell.rawValue)
                                .font(.duel(13, .heavy)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        Art(spell.tile).frame(width: 68).clipShape(.rect(cornerRadius: 4))
                        Text(field.canCast(spell) ? spell.effect : "Main phase only")
                            .font(.duel(11)).multilineTextAlignment(.center).lineLimit(2).frame(height: 30)
                    }.padding(6).frame(width: 146)
                        .background(Color.midnight.opacity(0.85), in: .rect(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(casting && spell == .rush ? .yellow : .white.opacity(0.45)))
                }.accessibilityIdentifier(spell.rawValue)
                    .disabled(!field.canCast(spell)).opacity(field.canCast(spell) ? 1 : 0.5)
            }
        }
    }

    var controls: some View {
        HStack(spacing: 8) {
            Button("Undo") { game.duel.undo(); clear() }.disabled(!game.duel.canUndo)
            Button("Restart") { game.duel.restart(puzzle); clear() }
            Button("Hint") { hint = true }
        }.buttonStyle(DuelButton())
    }

    func clear() {
        selected = nil
        casting = false
    }
}
