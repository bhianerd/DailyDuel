import SwiftUI
import CoreText
import ImageIO

extension Color {
    static let midnight = Color(red: 13/255, green: 16/255, blue: 38/255)
    static let sky = Color(red: 2/255, green: 156/255, blue: 253/255)
    static let rose = Color(red: 1, green: 71/255, blue: 133/255)
}

private enum Resources {
    static let typeface: String = {
        guard let url = Bundle.main.url(forResource: "NunitoSans", withExtension: "ttf"),
              let provider = CGDataProvider(url: url as CFURL),
              let font = CGFont(provider), let name = font.postScriptName else { return "AvenirNext-Medium" }
        CTFontManagerRegisterGraphicsFont(font, nil)
        return name as String
    }()
    static func bitmap(_ name: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
    static let tiles: [CGImage?] = {
        guard let sheet = bitmap("Doodles") else { return Array(repeating: nil, count: 9) }
        let side = sheet.width / 3
        return (0..<9).map { i in
            if i == 7 { return bitmap("Boar") }
            let rect = CGRect(x: i % 3 * side, y: i / 3 * side, width: side, height: side)
            return sheet.cropping(to: rect.insetBy(dx: 2, dy: 2))
        }
    }()
}

extension Font {
    static func duel(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .custom(Resources.typeface, fixedSize: size).weight(weight)
    }
}

extension Monster {
    var tile: Int {
        switch self {
        case .ox: return 0
        case .elf: return 1
        case .raider: return 2
        case .alex: return 3
        case .luster: return 4
        }
    }
}
extension Spell {
    var tile: Int {
        switch self {
        case .fissure: return 5
        case .smash: return 6
        case .rush: return 7
        }
    }
}

struct Art: View {
    let tile: Int
    init(_ tile: Int) { self.tile = tile }
    var body: some View {
        if let bitmap = Resources.tiles[tile] {
            Image(decorative: bitmap, scale: 1).resizable().interpolation(.high).aspectRatio(1, contentMode: .fit)
        } else {
            Image(systemName: "star.fill").foregroundStyle(.yellow)
        }
    }
}

struct DuelBackdrop: View {
    var body: some View {
        ZStack {
            Color.midnight
            RadialGradient(colors: [.rose.opacity(0.25), .clear], center: .topTrailing, startRadius: 0, endRadius: 380)
            RadialGradient(colors: [.sky.opacity(0.28), .clear], center: .bottomLeading, startRadius: 0, endRadius: 450)
        }
    }
}

struct Cover: View {
    let match: Match
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text("DAILY DUEL   /   " + match.date).font(.duel(11)).opacity(0.8)
                Text(match.puzzle.title).font(.duel(24, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                Text("Win this turn").font(.duel(14))
            }
            Spacer(minLength: 0)
            ZStack {
                Art(match.puzzle.allies[0].tile).frame(width: 68).clipShape(.rect(cornerRadius: 6))
                    .rotationEffect(.degrees(-14)).offset(x: -20, y: -5)
                Art(match.puzzle.foes[0].tile).frame(width: 68).clipShape(.rect(cornerRadius: 6))
                    .rotationEffect(.degrees(12)).offset(x: 16, y: 8)
            }.frame(width: 112)
        }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(.white).background(DuelBackdrop())
    }
}
