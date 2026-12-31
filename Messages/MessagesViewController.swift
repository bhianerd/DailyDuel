import Messages
import SwiftUI

final class MessagesViewController: MSMessagesAppViewController {
    private let game = Game()

    override func viewDidLoad() {
        super.viewDidLoad()
        game.expand = { [weak self] in self?.requestPresentationStyle(.expanded) }
        game.insert = { [weak self] in self?.compose($0) }
        game.insertTournament = { [weak self] in self?.composeTournament($0) }
        let host = UIHostingController(rootView: Table(game: game))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        loadViewIfNeeded()
        route(conversation.selectedMessage, in: conversation)
    }

    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        route(message, in: conversation)
    }

    private func route(_ message: MSMessage?, in conversation: MSConversation) {
        game.notice = ""
        if var link = message?.url.flatMap(TournamentLink.init(url:)) {
            if message?.senderParticipantIdentifier == conversation.localParticipantIdentifier {
                link.score = nil
            }
            game.showTournament(link)
            return
        }
        var challenge = message?.url.flatMap(Challenge.init(url:))
        if let match = challenge?.match, message?.senderParticipantIdentifier == conversation.localParticipantIdentifier {
            challenge = Challenge(match)
        }
        game.start(challenge, open: challenge != nil)
        if game.open { requestPresentationStyle(.expanded) }
        else if message != nil { game.notice = "This challenge version is unavailable." }
    }

    private func compose(_ challenge: Challenge) {
        let cover = Cover(match: challenge.match).frame(width: 600, height: 300).scaleEffect(1.5)
        insert(url: challenge.url, title: challenge.match.puzzle.title, caption: challenge.caption,
               image: ImageRenderer(content: cover).uiImage)
    }

    private func composeTournament(_ link: TournamentLink) {
        let cover = VStack(spacing: 12) {
            Text("100th YCS   /   ROUND 10").font(.duel(22)).foregroundStyle(Color.sky)
            Text("The last draw").font(.duel(52, .heavy))
            Text("1,600 LP   vs   1,600 LP").font(.duel(26))
        }.foregroundStyle(.white).frame(width: 600, height: 300).background(DuelBackdrop())
        insert(url: link.url, title: "The last draw", caption: link.caption,
               image: ImageRenderer(content: cover).uiImage)
    }

    private func insert(url: URL, title: String, caption: String, image: UIImage?) {
        guard let conversation = activeConversation else {
            game.notice = "Open a conversation to share."
            return
        }
        let layout = MSMessageTemplateLayout()
        layout.image = image
        layout.caption = "DailyDuel • " + title
        layout.subcaption = caption
        let message = MSMessage()
        message.url = url
        message.layout = layout
        message.summaryText = "DailyDuel • " + caption
        conversation.insert(message) { [weak self] error in
            DispatchQueue.main.async {
                if let error { self?.game.notice = error.localizedDescription }
                else { self?.requestPresentationStyle(.compact) }
            }
        }
    }
}
