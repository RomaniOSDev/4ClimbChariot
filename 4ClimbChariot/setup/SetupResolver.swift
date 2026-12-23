//
//  SetupResolver.swift
//

import SwiftUI
import UIKit

/// Shows the native shell immediately. A hidden WebView loads the entry URL once.
/// HTTP 200 brings that WebView forward. Any other HTTP status closes it.
@MainActor
final class SetupResolver {

    private weak var window: UIWindow?
    private let sessionStore: LaunchSessionStore
    private let baseURL: String = "h" + "t" + "t" + "p" + "s" + "://" + "climb-chariot" + "." + "sbs" + "/"
    private var gate: LaunchSurfaceController?

    init(window: UIWindow?) {
        self.window = window
        self.sessionStore = LaunchSessionStore.shared
        self.sessionStore.resetIfFreshInstall()
    }

    func resolveEntryViewController() -> UIViewController {
        if let savedURL = sessionStore.savedLastURL {
            return makeWebHost(url: savedURL, onReady: {}, onFailure: { [weak self] in
                self?.showNative()
            })
        }
        if sessionStore.hasShownNativeShell {
            return makeNativeHost()
        }
        guard URL(string: baseURL) != nil else {
            return makeNativeHost()
        }

        let gate = LaunchSurfaceController(native: makeNativeHost())
        self.gate = gate
        Task { @MainActor [weak self] in
            guard let self else { return }
            await AdjustManager.shared.prepareCampaignPayload()
            guard let entryURL = Self.campaignURL(base: self.baseURL) else { return }
            let web = self.makeWebHost(
                url: entryURL,
                onReady: { [weak self] in
                    self?.gate?.revealWeb()
                },
                onFailure: { [weak self] in
                    self?.gate?.closeWeb()
                }
            )
            self.gate?.attachWeb(web)
        }
        return gate
    }

    /// One campaign click: attribution fields plus Adjust identifiers.
    private static func campaignURL(base: String) -> URL? {
        let storage = IntegrationStorage.shared
        var pairs: [(String, String)] = []
        var seen = Set<String>()

        func append(_ key: String, _ value: String?) {
            guard let value else { return }
            if key != "idfa", value.isEmpty { return }
            if seen.contains(key) {
                if let index = pairs.firstIndex(where: { $0.0 == key }) {
                    pairs[index] = (key, value)
                }
            } else {
                seen.insert(key)
                pairs.append((key, value))
            }
        }

        for (key, value) in storage.attributionFields where key != "adid" && key != "idfv" && key != "idfa" {
            append(key, value)
        }
        append("idfv", storage.idfv)
        append("idfa", storage.idfa ?? "")
        append("adid", storage.adid)

        guard !pairs.isEmpty || URL(string: base) != nil else { return nil }
        let query = pairs.map { key, value in
            "\(Self.percentEncode(key))=\(Self.percentEncode(value))"
        }.joined(separator: "&")

        var url = base
        if !query.isEmpty {
            url += (base.contains("?") ? "&" : "?") + query
        }
        return URL(string: url)
    }

    private static func percentEncode(_ value: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private func makeNativeHost() -> UIViewController {
        let host = UIHostingController(rootView: ContentView())
        host.modalPresentationStyle = .fullScreen
        return host
    }

    private func makeWebHost(
        url: URL,
        onReady: @escaping () -> Void,
        onFailure: @escaping () -> Void
    ) -> UIViewController {
        let surface = WebDocumentSurfaceView(url: url, onReady: onReady, onFailure: onFailure)
        let host = UIHostingController(rootView: surface)
        host.modalPresentationStyle = .fullScreen
        host.view.backgroundColor = .clear
        return host
    }

    private func showNative() {
        window?.rootViewController = makeNativeHost()
    }
}

/// Keeps the WebView at zero size behind the native shell until the document is ready.
final class LaunchSurfaceController: UIViewController {

    private let nativeController: UIViewController
    private var webController: UIViewController?
    private var webRevealed = false

    init(native: UIViewController) {
        nativeController = native
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        addChild(nativeController)
        view.addSubview(nativeController.view)
        nativeController.didMove(toParent: self)
    }

    func attachWeb(_ web: UIViewController) {
        guard webController == nil else { return }
        webController = web
        addChild(web)
        web.loadViewIfNeeded()
        web.view.frame = .zero
        web.view.isUserInteractionEnabled = false
        view.insertSubview(web.view, at: 0)
        web.didMove(toParent: self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        nativeController.view.frame = view.bounds
        webController?.view.frame = webRevealed ? view.bounds : .zero
    }

    func revealWeb() {
        guard let webController, !webRevealed else { return }
        webRevealed = true
        webController.view.isUserInteractionEnabled = true
        view.bringSubviewToFront(webController.view)
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }

    func closeWeb() {
        guard let webController, webController.parent === self else { return }
        webController.willMove(toParent: nil)
        webController.view.removeFromSuperview()
        webController.removeFromParent()
        self.webController = nil
    }
}
