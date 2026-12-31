import SwiftUI

private let mint = Color(red: 0.43, green: 0.96, blue: 0.8)
private let ink = Color(red: 0.045, green: 0.072, blue: 0.14)

@MainActor final class Game: ObservableObject {
    @Published var match = Match.today()
    @Published var practice: Int?
    @Published var duel = Duel.load(.today()) {
        didSet { if practice == nil { duel.save(match) } }
    }
    @Published var open = false
    @Published var incoming: Challenge?
    @Published var notice = ""
    var expand: (() -> Void)?
    var insert: ((Challenge) -> Void)?
    var puzzle: Puzzle { practice.map { Puzzle.all[$0] } ?? match.puzzle }
    func start(_ challenge: Challenge? = nil, practice index: Int? = nil, open show: Bool = true) {
        notice = ""
        practice = index
        incoming = challenge
        match = challenge?.match ?? .today()
        duel = index == nil ? Duel.load(match) : Duel(puzzle)
        open = show
    }
}

struct Cover: View {
    let match: Match
    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, ink], startPoint: .topLeading, endPoint: .bottomTrailing)
            ForEach(-2...2, id: \.self) { i in
                RoundedRectangle(cornerRadius: 14).stroke(mint.opacity(0.24), lineWidth: 2)
                    .frame(width: 80, height: 110).rotationEffect(.degrees(Double(i)*18))
                    .offset(x: CGFloat(i)*34, y: 24)
            }
            VStack(spacing: 6) {
                Text("DAILY DUEL    /    " + match.date).font(.caption.bold()).tracking(1).foregroundStyle(mint)
                Text(match.puzzle.title).font(.title.bold())
                Text("WIN THIS TURN").font(.caption.bold()).tracking(2)
            }.foregroundStyle(.white).shadow(radius: 5)
        }.clipped()
    }
}

struct Table: View {
    @ObservedObject var game: Game
    @Environment(\.scenePhase) var phase
    @State private var casting = false
    @State private var selected: Monster?
    @State private var hint = false
    private var field: Field { game.duel.field }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if game.open { board } else { menu }
                if !game.notice.isEmpty { Text(game.notice).font(.callout) }
            }.frame(maxWidth: 480).padding().frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [ink, Color.indigo.opacity(0.25)], startPoint: .top, endPoint: .bottom).background(ink).ignoresSafeArea())
        .preferredColorScheme(.dark).foregroundStyle(.white).tint(mint)
        .alert("Hint", isPresented: $hint) { Button("Got it") {} } message: { Text(game.puzzle.hint) }
        .onChange(of: phase) { _, new in
            if new == .active && !game.open { game.start(open: false) }
        }
        .onChange(of: game.match) { clear() }
        .onChange(of: game.open) { clear() }
        .onChange(of: game.incoming) { clear() }
    }

    @ViewBuilder var menu: some View {
        Button {
            game.start()
            game.expand?()
        } label: {
            VStack(spacing: 0) {
                Cover(match: game.match).frame(height: 112)
                Text(game.duel.score.map { "Solved • \($0) \($0 == 1 ? "try" : "tries") →" } ?? "Play today’s puzzle →")
                    .font(.headline).foregroundStyle(ink)
                    .frame(maxWidth: .infinity).padding(10).background(mint)
            }.clipShape(RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(.plain).accessibilityIdentifier("play")
        if let insert = game.insert {
            Button("Challenge a friend") { insert(Challenge(.today())) }.buttonStyle(.bordered)
        } else {
            Text("Compete from + in Messages. Scores here stay in the practice app.")
                .font(.callout).multilineTextAlignment(.center)
        }
        Divider()
        Text("PRACTICE  /  UNSCORED").tracking(1).font(.caption.bold()).foregroundStyle(mint)
        ForEach(Puzzle.all.indices, id: \.self) { index in
            Button {
                game.start(practice: index)
                game.expand?()
            } label: {
                HStack {
                    Text("0\(index+1)").foregroundStyle(mint)
                    Text(Puzzle.all[index].title).bold()
                    Spacer()
                    Image(systemName: "chevron.right")
                }.padding().background(.white.opacity(0.07), in: .rect(cornerRadius: 14))
            }.buttonStyle(.plain).accessibilityIdentifier("practice-\(index)")
        }
        Text("Unofficial Yu-Gi-Oh! puzzles • All monsters start in Attack Position. Normal Spells must precede battle. Each undo or restart after a move adds a try. First solve counts.")
            .font(.footnote).foregroundStyle(.secondary)
    }

    @ViewBuilder var board: some View {
        HStack {
            Button { game.start(open: false) } label: {
                Label("Challenges", systemImage: "chevron.left").labelStyle(.iconOnly)
            }
            VStack(alignment: .leading) {
                Text(game.practice == nil ? game.match.date + " UTC" : "PRACTICE").font(.caption).foregroundStyle(mint)
                Text(game.puzzle.title).font(.headline)
            }
            Spacer()
            Text("Try \(game.duel.attempts)").font(.subheadline.monospacedDigit())
        }
        if let comparison = game.incoming?.comparison(game.duel.score) {
            Text(comparison).bold().foregroundStyle(mint)
        }
        Text("Win this turn • Each ally attacks once").font(.callout).foregroundStyle(mint)
        life("Rival", field.enemy, game.puzzle.lp, .pink)
        if field.foes.isEmpty {
            Text("Open field").frame(height: 82).foregroundStyle(.secondary)
        } else {
            HStack { ForEach(field.foes, id: \.self) { card(Target($0, true)) } }
        }
        Divider()
        HStack { ForEach(field.allies, id: \.self) { card(Target($0)) } }
        life("You", field.life, 2400, mint)
        if field.over {
            Text(field.won ? "Victory in one turn!" : "Turn over • Try again")
                .font(.headline).foregroundStyle(field.won ? mint : .orange)
            Text(field.log).font(.callout)
        } else {
            ForEach(field.hand, id: \.self) { spell in
                Button {
                    selected = nil
                    if spell == .rush { casting.toggle() }
                    else { game.duel.cast(spell); clear() }
                } label: {
                    HStack {
                        Image(systemName: "sparkles").foregroundStyle(mint)
                        VStack(alignment: .leading) {
                            Text(casting && spell == .rush ? "Cancel Rush" : spell.rawValue).bold()
                            Text(field.canCast(spell) ? spell.effect : "Main phase only").font(.footnote)
                        }
                        Spacer()
                    }.padding(10).background(.indigo.opacity(0.4), in: .rect(cornerRadius: 12))
                }.buttonStyle(.plain).accessibilityIdentifier(spell.rawValue)
                    .disabled(!field.canCast(spell)).opacity(field.canCast(spell) ? 1 : 0.5)
            }
            if let selected, field.foes.isEmpty {
                Button("Attack directly") {
                    game.duel.attack(selected)
                    clear()
                }.accessibilityIdentifier("direct").buttonStyle(.borderedProminent).foregroundStyle(ink)
            } else {
                Text(casting ? "Tap a monster to boost." : selected != nil ? "Tap a rival to battle." : field.log).font(.callout)
            }
        }
        HStack {
            Button("Undo") { game.duel.undo(); clear() }.disabled(!game.duel.canUndo)
            Spacer()
            Button("Restart") { game.duel.restart(game.puzzle); clear() }
            Spacer()
            Button("Hint") { hint = true }
        }.buttonStyle(.bordered)
        if game.practice == nil, let score = game.duel.score {
            Text("First solve • \(score) \(score == 1 ? "try" : "tries")").font(.callout)
            if let insert = game.insert {
                Button("Share result in Messages") { insert(Challenge(game.match, score: score)) }
                    .buttonStyle(.borderedProminent).foregroundStyle(ink)
            }
        }
    }

    func clear() {
        selected = nil
        casting = false
    }

    func life(_ name: String, _ value: Int, _ max: Int, _ color: Color) -> some View {
        HStack {
            Text(name)
            ProgressView(value: Double(value), total: Double(max)).tint(color)
            Text("\(value) LP").monospacedDigit()
        }.font(.subheadline.bold())
    }

    func card(_ target: Target) -> some View {
        let unit = target.monster
        let rival = target.rival
        let color: Color = rival ? .pink : mint
        let active = casting || (rival ? selected != nil : selected == unit)
        let spent = !rival && field.spent.contains(unit)
        return Button {
            if casting { game.duel.cast(.rush, on: target); clear() }
            else if rival, let selected { game.duel.attack(selected, unit); clear() }
            else { selected = selected == unit ? nil : unit }
        } label: {
            VStack(spacing: 5) {
                Image(systemName: rival ? "chevron.down" : "chevron.up").foregroundStyle(color)
                Text(unit.rawValue).font(.subheadline.bold()).multilineTextAlignment(.center)
                    .frame(minHeight: 34)
                Text("\(field.power(target)) ATK").font(.subheadline.bold()).foregroundStyle(color)
                Text(spent ? "SPENT" : "\(unit.stats.def) DEF").font(.caption)
            }.padding(.vertical, 8).frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [color.opacity(0.24), ink], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(active ? .white : color.opacity(0.5), lineWidth: active ? 2 : 1))
        }.buttonStyle(.plain).accessibilityIdentifier((rival ? "foe-" : "ally-") + unit.rawValue)
            .disabled(field.over || (!casting && (rival ? selected == nil : spent)))
            .opacity(spent ? 0.5 : 1)
    }
}
