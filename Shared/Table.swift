import SwiftUI

private let mint = Color(red: 0.43, green: 0.96, blue: 0.8)
private let ink = Color(red: 0.045, green: 0.072, blue: 0.14)

@MainActor final class Game: ObservableObject {
    @Published var duel = Duel()
    @Published var open = false
    @Published var incoming: Challenge?
    @Published var notice = ""
    var expand: (() -> Void)?
    var insert: ((Challenge) -> Void)?
}

struct Cover: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, ink], startPoint: .topLeading, endPoint: .bottomTrailing)
            ForEach(-2...2, id: \.self) { i in
                RoundedRectangle(cornerRadius: 14).stroke(mint.opacity(0.24), lineWidth: 2)
                    .frame(width: 80, height: 110).rotationEffect(.degrees(Double(i)*18))
                    .offset(x: CGFloat(i)*34, y: 24)
            }
            VStack(spacing: 6) {
                Image(systemName: "water.waves").font(.largeTitle).foregroundStyle(mint)
                Text(Challenge.title).font(.title.bold())
                Text("01   /   WIN THIS TURN").font(.caption.bold()).tracking(2)
            }.foregroundStyle(.white).shadow(radius: 5)
        }.clipped()
    }
}

struct Table: View {
    @ObservedObject var game: Game
    @State private var casting = false
    @State private var selected: Unit?
    @State private var hint = false
    private var field: Field { game.duel.field }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if game.open { board } else {
                    Button {
                        clear()
                        game.open = true
                        game.expand?()
                    } label: {
                        VStack(spacing: 0) {
                            Cover().frame(height: 120)
                            Text(game.duel.canUndo ? "Resume puzzle →" : "Play challenge →")
                                .font(.headline).foregroundStyle(ink)
                                .frame(maxWidth: .infinity).padding(10).background(mint)
                        }.clipShape(RoundedRectangle(cornerRadius: 18))
                    }.buttonStyle(.plain).accessibilityIdentifier("play")
                    if let incoming = game.incoming, incoming.score != nil { Text(incoming.caption) }
                    if let insert = game.insert {
                        Button("Challenge a friend") { insert(Challenge()) }.buttonStyle(.bordered)
                    } else {
                        Text("Practice here. To challenge a friend, open DailyDuel from + in Messages.")
                            .font(.callout).multilineTextAlignment(.center)
                    }
                }
                if !game.notice.isEmpty { Text(game.notice).font(.callout) }
            }.frame(maxWidth: 480).padding().frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [ink, Color.indigo.opacity(0.25)], startPoint: .top, endPoint: .bottom).background(ink).ignoresSafeArea())
        .preferredColorScheme(.dark).foregroundStyle(.white).tint(mint)
        .alert("Hint", isPresented: $hint) {
            Button("Got it") {}
        } message: { Text("Your two attackers add up to exactly 2,400. How can you keep both out of battle with the guard?") }
    }

    @ViewBuilder var board: some View {
        HStack {
            Button { clear(); game.open = false } label: {
                Label("Challenges", systemImage: "chevron.left").labelStyle(.iconOnly)
            }
            Text(Challenge.title).font(.headline)
            Spacer()
            Text("Try \(game.duel.attempts)").font(.subheadline.monospacedDigit())
        }
        Text("Win this turn • Each ally attacks once").font(.callout).foregroundStyle(mint)
        life("Rival", field.enemy, .pink)
        card(.sentinel, "shield.lefthalf.filled", .pink)
        Divider().overlay(.white.opacity(0.25))
        HStack(spacing: 12) {
            card(.fox, "flame.fill", .orange)
            card(.kite, "sun.max.fill", .yellow)
        }
        life("You", field.life, mint)
        if field.over {
            Text(field.won ? "Victory in one turn!" : "Turn over • No attacks left")
                .font(.headline).foregroundStyle(field.won ? mint : .orange)
            Text(field.log).font(.callout)
            if field.won, let insert = game.insert {
                Button("Share result in Messages") { insert(Challenge(score: game.duel.attempts)) }
                    .buttonStyle(.borderedProminent).foregroundStyle(ink)
            }
        } else {
            Button {
                selected = nil
                casting.toggle()
            } label: {
                HStack {
                    Image(systemName: "wind").font(.title)
                    VStack(alignment: .leading) {
                        Text(casting ? "Cancel Slipstream" : "Slipstream").bold()
                        Text(field.returned.map { "In hand • " + $0.rawValue } ?? "Return one monster to hand").font(.footnote)
                    }
                    Spacer()
                    Text(field.returned == nil ? "SPELL" : "USED").font(.caption.bold())
                }.padding(12).background(.indigo.opacity(0.45), in: .rect(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(casting ? mint : .clear, lineWidth: 2))
            }.accessibilityIdentifier("spell").disabled(field.returned != nil).opacity(field.returned == nil ? 1 : 0.65)
            if let selected {
                Button(field.present.contains(.sentinel) ? "Attack Tide Guard" : "Attack directly for \(selected.power)") {
                    game.duel.attack(selected)
                    clear()
                }.accessibilityIdentifier("attack").buttonStyle(.borderedProminent).foregroundStyle(ink)
            } else {
                Text(casting ? "Tap any monster to return it." : field.log).font(.callout)
            }
        }
        HStack {
            Button("Undo") { game.duel.undo(); clear() }.disabled(!game.duel.canUndo)
            Spacer()
            Button("Restart") { game.duel.restart(); clear() }
            Spacer()
            Button("Hint") { hint = true }
        }.buttonStyle(.bordered)
    }

    func clear() {
        selected = nil
        casting = false
        game.notice = ""
    }

    func life(_ name: String, _ value: Int, _ color: Color) -> some View {
        HStack {
            Text(name)
            ProgressView(value: Double(value), total: 2400).tint(color)
            Text("\(value) LP").monospacedDigit()
        }.font(.subheadline.bold())
    }

    func card(_ unit: Unit, _ symbol: String, _ color: Color) -> some View {
        let present = field.present.contains(unit)
        let ready = field.ready.contains(unit)
        let active = present && (casting || selected == unit)
        return Button {
            if casting { game.duel.recall(unit); clear() }
            else { selected = selected == unit ? nil : unit }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: present ? symbol : "circle.dashed")
                    .font(.largeTitle).foregroundStyle(color).shadow(color: color.opacity(0.6), radius: 10)
                Text(unit.rawValue).font(.headline)
                Text(present ? (field.spent.contains(unit) ? "SPENT" : "\(unit.power) ATK") :
                        (field.returned == unit ? "IN HAND" : "FALLEN"))
                    .font(.caption.bold().monospacedDigit()).foregroundStyle(color)
            }.padding(.vertical, 10).frame(maxWidth: 165)
            .background(LinearGradient(colors: [color.opacity(0.28), ink], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(active ? mint : color.opacity(0.5), lineWidth: active ? 3 : 1))
        }.buttonStyle(.plain).accessibilityIdentifier(unit.rawValue).disabled(field.over || !present || (!casting && !ready))
            .opacity(present && !field.spent.contains(unit) ? 1 : 0.5)
    }
}
