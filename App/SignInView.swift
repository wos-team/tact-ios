import SwiftUI
import WebKit

struct SignInView: UIViewRepresentable {
    // Silent reconnect only: the invisible web view may click through the THERS
    // attribute-release consent. The visible sheet never auto-clicks anything.
    var silent = false
    let onConnected: ([SessionCookie]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(silent: silent, onConnected: onConnected) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.load(URLRequest(url: TACTClient.login))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        private var completed = false
        private let silent: Bool
        private let onConnected: ([SessionCookie]) -> Void

        init(silent: Bool, onConnected: @escaping ([SessionCookie]) -> Void) {
            self.silent = silent
            self.onConnected = onConnected
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // When the TACT session dies but the THERS login survives, the IdP stops at an
            // attribute-release consent (Accept) page. The invisible web view cannot be
            // tapped, so click Accept for it. This flow started at TACT's login, so the
            // consent is for TACT by construction. Password/MFA pages are left alone:
            // silent reconnect just times out and the manual button stays.
            if silent, !completed, let url = webView.url, url.scheme == "https",
               let host = url.host, host != TACTClient.host,
               host.hasSuffix(".thers.ac.jp") || host.hasSuffix(".nagoya-u.ac.jp") {
                let js = """
                (() => {
                  if (document.querySelector('input[type="password"]')) return;
                  const btn = [...document.querySelectorAll('button, input[type="submit"]')]
                    .find(el => /^(accept|同意する|同意|許可する|許可)$/i
                      .test((el.textContent || el.value || '').trim()));
                  if (btn) btn.click();
                })()
                """
                webView.evaluateJavaScript(js) { _, _ in }
                return
            }

            guard !completed, let url = webView.url,
                  url.scheme == "https", url.host == TACTClient.host,
                  url.path.hasPrefix("/portal"), !url.path.hasPrefix("/portal/login") else { return }

            webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                guard !self.completed else { return }
                let tactCookies = cookies.filter { cookie in
                    // Only TACT-origin cookies are needed for the native API client.
                    cookie.domain.trimmingCharacters(in: CharacterSet(charactersIn: "."))
                        .caseInsensitiveCompare(TACTClient.host) == .orderedSame
                }.map(SessionCookie.init)

                guard tactCookies.contains(where: { $0.applies(to: "/direct/session/current.json") }) else { return }
                self.completed = true
                self.onConnected(tactCookies)
            }
        }
    }
}
