import SwiftUI

@main struct DailyDuelApp: App {
    @StateObject private var game = Game()
    var body: some Scene {
        WindowGroup { Table(game: game) }
    }
}
