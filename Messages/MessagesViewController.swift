import Messages
import SwiftUI

final class MessagesViewController: MSMessagesAppViewController {
    private let game = Game()

    override func viewDidLoad() {
        super.viewDidLoad()
        game.expand = { [weak self] in self?.requestPresentationStyle(.expanded) }
        game.insert = { [weak self] in self?.compose($0) }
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
        var challenge = message?.url.flatMap(Challenge.init(url:))
        if let match = challenge?.match, message?.senderParticipantIdentifier == conversation.localParticipantIdentifier {
            challenge = Challenge(match)
        }
        game.start(challenge, open: challenge != nil)
        if game.open { requestPresentationStyle(.expanded) }
        else if message != nil { game.notice = "This challenge version is unavailable." }
    }

    private func compose(_ challenge: Challenge) {
        guard let conversation = activeConversation else {
            game.notice = "Open a conversation to share."
            return
        }
        let layout = MSMessageTemplateLayout()
        layout.image = ImageRenderer(content: Cover(match: challenge.match).frame(width: 600, height: 300).scaleEffect(1.5)).uiImage
        layout.caption = "DailyDuel • " + challenge.match.puzzle.title
        layout.subcaption = challenge.caption
        let message = MSMessage()
        message.url = challenge.url
        message.layout = layout
        message.summaryText = "DailyDuel • " + challenge.caption
        conversation.insert(message) { [weak self] error in
            DispatchQueue.main.async {
                if let error { self?.game.notice = error.localizedDescription }
                else { self?.requestPresentationStyle(.compact) }
            }
        }
    }
}
