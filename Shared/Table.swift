import SwiftUI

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

struct Table: View {
    @ObservedObject var game: Game
    @Environment(\.scenePhase) var phase

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                if game.open {
                    Board(game: game).id(game.match.key + String(game.practice ?? -1))
                } else { menu.padding(16) }
                if !game.notice.isEmpty { Text(game.notice).font(.duel(14)) }
            }.frame(maxWidth: 480).frame(maxWidth: .infinity)
        }.background(DuelBackdrop().ignoresSafeArea())
            .preferredColorScheme(.dark).foregroundStyle(.white).tint(.sky)
            .onChange(of: phase) { _, value in
                if value == .active && !game.open { game.start(open: false) }
            }
    }

    @ViewBuilder var menu: some View {
        Button {
            game.start()
            game.expand?()
        } label: {
            VStack(spacing: 0) {
                Cover(match: game.match).frame(height: 106)
                Text(game.duel.score == nil ? "Play today’s puzzle →" : "View your result →")
                    .font(.duel(16)).foregroundStyle(Color.midnight)
                    .frame(maxWidth: .infinity).frame(height: 44).background(.white)
            }.clipShape(.rect(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.25)))
        }.buttonStyle(.plain).accessibilityIdentifier("play")
        if let insert = game.insert {
            Button("Challenge a friend") { insert(Challenge(.today())) }
                .buttonStyle(DuelButton()).padding(.vertical, 8)
        } else {
            Text("Challenge friends from + in Messages. Practice scores stay here.")
                .font(.duel(14, .regular)).multilineTextAlignment(.center).padding(8)
        }
        Text("PRACTICE   /   UNSCORED").font(.duel(12)).opacity(0.75).padding(.top, 8)
        ForEach(Puzzle.all.indices, id: \.self) { index in
            let puzzle = Puzzle.all[index]
            Button {
                game.start(practice: index)
                game.expand?()
            } label: {
                HStack(spacing: 16) {
                    Art(puzzle.foes[0].tile).frame(width: 48).clipShape(.rect(cornerRadius: 5))
                    VStack(alignment: .leading) {
                        Text(puzzle.title).font(.duel(17))
                        Text("\(puzzle.foes.count) rivals  •  \(puzzle.lp) LP").font(.duel(13)).opacity(0.75)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }.padding(12).background(.white.opacity(0.05), in: .rect(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.2)))
            }.buttonStyle(.plain).accessibilityIdentifier("practice-\(index)")
        }
        Text("All monsters are in Attack Position. Play Normal Spells before battle. Each undo or restart after a move adds a try. Your first solve counts.")
            .font(.duel(14, .regular)).opacity(0.8).padding(.top, 8)
    }
}

struct DuelButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.duel(14)).padding(.horizontal, 16).frame(height: 40)
            .background(.white.opacity(configuration.isPressed ? 0.2 : 0.04), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.35))).opacity(enabled ? 1 : 0.4)
    }
}
