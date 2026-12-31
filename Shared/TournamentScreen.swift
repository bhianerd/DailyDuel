import SwiftUI
import WebKit

struct TournamentScreen: View {
    @ObservedObject var game: Game
    let link: TournamentLink
    @State private var offline = false
    @State private var failed = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    game.start(open: false)
                } label: {
                    Label("DailyDuel", systemImage: "chevron.left").frame(minHeight: 40)
                }.accessibilityIdentifier("leave-tournament")
                Spacer()
                Text(offline ? "Offline" : "Tournament puzzle").font(.duel(12)).opacity(0.75)
            }.padding(.horizontal, 16)
            if !game.notice.isEmpty { Text(game.notice).font(.duel(13)) }
            if failed {
                Spacer()
                Text("This device couldn’t load the duel engine.")
                Button("Retry") { failed = false; offline = true }.buttonStyle(DuelButton())
                Spacer()
            } else {
                TournamentView(link: link, offline: offline, share: game.insertTournament,
                               fallback: { if offline { failed = true } else { offline = true } },
                               external: { openURL($0) }).id(offline)
            }
        }.font(.duel(16)).foregroundStyle(.white).tint(.sky)
            .background(Color.midnight.ignoresSafeArea()).preferredColorScheme(.dark)
    }
}

private struct TournamentView: UIViewRepresentable {
    let link: TournamentLink
    let offline: Bool
    let share: ((TournamentLink) -> Void)?
    let fallback: () -> Void
    let external: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let controller = configuration.userContentController
        controller.add(context.coordinator, name: "duel")
        if share == nil { controller.addUserScript(WKUserScript(source: "window.dailyPractice = true", injectionTime: .atDocumentStart, forMainFrameOnly: true)) }
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        if offline {
            if let local = context.coordinator.local {
                view.loadFileURL(local, allowingReadAccessTo: local.deletingLastPathComponent())
            } else { DispatchQueue.main.async { fallback() } }
        } else {
            view.load(URLRequest(url: link.url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 6))
        }
        context.coordinator.armTimeout()
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        coordinator.active = false
        coordinator.timeout?.cancel()
        view.navigationDelegate = nil
        view.configuration.userContentController.removeScriptMessageHandler(forName: "duel")
        view.stopLoading()
    }

    @MainActor final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        let parent: TournamentView
        let local: URL?
        var timeout: Task<Void, Never>?
        var active = true
        var ready = false
        init(_ parent: TournamentView) {
            self.parent = parent
            var parts = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "docs")
                .flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }
            parts?.fragment = parent.link.url.fragment
            local = parts?.url
        }
        func armTimeout() {
            timeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(10)) } catch { return }
                if self?.ready == false { self?.fail() }
            }
        }
        func fail() {
            guard active else { return }
            active = false
            timeout?.cancel()
            parent.fallback()
        }
        func permits(_ url: URL?) -> Bool {
            guard let url else { return false }
            if parent.offline { return url.isFileURL && url.standardizedFileURL.path == local?.standardizedFileURL.path }
            return TournamentLink(url: url) == parent.link
        }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let target = action.request.url
            if action.targetFrame?.isMainFrame == true, permits(target) {
                decisionHandler(.allow)
                return
            }
            decisionHandler(.cancel)
            if action.navigationType == .linkActivated, let target, target.scheme == "https",
               ["github.com", "yugiohblog.konami.com"].contains(target.host ?? "") {
                parent.external(target)
            } else if !ready { fail() }
        }
        func webView(_ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail() }
        func webView(_ view: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail() }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { fail() }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard active, message.frameInfo.isMainFrame, permits(message.webView?.url),
                  let body = message.body as? [String:Any], let action = body["action"] as? String else { return }
            switch action {
            case "ready":
                ready = true
                timeout?.cancel()
            case "failed": fail()
            case "share":
                guard ready, let tries = body["tries"] as? Int, (0...999999).contains(tries) else { return }
                parent.share?(TournamentLink(score: tries == 0 ? nil : tries))
            default: break
            }
        }
    }
}
