import SwiftUI
import WebKit

// ================= App 入口 =================
@main
struct XueXiBrushApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

// ================= UI =================
struct ContentView: View {
    @StateObject private var engine = BrushEngine()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("开始刷课") { engine.start() }
                    .buttonStyle(.borderedProminent)
                Button("停止") { engine.stop() }
                    .buttonStyle(.bordered)
                Button("刷新") { engine.webView.reload() }
                    .buttonStyle(.bordered)
                Spacer()
                Text(engine.status)
                    .font(.footnote)
                    .lineLimit(1)
                    .foregroundColor(.secondary)
            }
            .padding(8)
            Divider()
            WebViewContainer(engine: engine)
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let engine: BrushEngine
    func makeUIView(context: Context) -> WKWebView { engine.webView }
    func updateUIView(_ v: WKWebView, context: Context) {}
}

// ================= 刷课引擎 =================
final class BrushEngine: NSObject, ObservableObject,
                         WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    @Published var status = "就绪"

    let webView: WKWebView

    private enum Phase { case idle, list, card, back }
    private var phase: Phase = .idle
    private var mode = 0            // 0=视频 1=文章
    private var target = 30
    private var done = 0
    private var stopped = false
    private var currentTitle = ""
    private var timer: DispatchWorkItem?

    private let videoURL = URL(string: "https://www.xuexi.cn/navigate/learning")!
    private let articleURL = URL(string: "https://www.xuexi.cn/")!

    override init() {
        let uc = WKUserContentController()
        if let url = Bundle.main.url(forResource: "brush", withExtension: "js"),
           let js = try? String(contentsOf: url, encoding: .utf8) {
            uc.addUserScript(WKUserScript(source: js,
                                          injectionTime: .atDocumentEnd,
                                          forMainFrameOnly: false))
        }
        let config = WKWebViewConfiguration()
        config.userContentController = uc
        config.websiteDataStore = .default()   // 持久化登录 cookie
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        uc.add(self, name: "log")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        // 明确手机 UA, 确保站点返回移动版页面
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        webView.load(URLRequest(url: articleURL))
    }

    func start() {
        guard phase == .idle else { return }
        stopped = false
        mode = 0
        target = 30
        done = 0
        phase = .list
        webView.load(URLRequest(url: videoURL))
        setStatus("开始刷视频")
    }

    func stop() {
        stopped = true
        timer?.cancel()
        setStatus("已停止")
    }

    // 网页跳转完成
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !stopped else { return }
        switch phase {
        case .list:
            clickNext()
        case .card:
            beginStay()
        case .back:
            advance()
        case .idle:
            break
        }
    }

    private func clickNext() {
        eval("window.__brushHelpers && __brushHelpers.click(\(done))") { [weak self] title in
            guard let self = self, !self.stopped else { return }
            self.currentTitle = title ?? "?"
            self.setStatus("\(self.mode == 0 ? "视频" : "文章") \(self.done + 1)/\(self.target): \(self.currentTitle)")
            self.phase = .card   // 等卡片页 didFinish
        }
    }

    private func beginStay() {
        let stay: Double = mode == 0 ? .random(in: 9...14) : .random(in: 12...20)
        timer?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.leaveCard() }
        timer = work
        DispatchQueue.main.asyncAfter(deadline: .now() + stay, execute: work)
        if mode == 1 {
            for i in 1...4 {
                DispatchQueue.main.asyncAfter(deadline: .now() + stay * Double(i) / 5.0) {
                    self.eval("window.__brushHelpers && __brushHelpers.scroll()", completion: nil)
                }
            }
        }
    }

    private func leaveCard() {
        eval("window.__brushHelpers && __brushHelpers.toast('返回列表')", completion: nil)
        webView.goBack()
        phase = .back          // 等列表页 didFinish
    }

    private func advance() {
        done += 1
        if done >= target {
            if mode == 0 {
                mode = 1
                target = 25
                done = 0
                setStatus("视频完成, 开始刷文章")
                webView.load(URLRequest(url: articleURL))
                phase = .list
            } else {
                setStatus("本轮完成 ✔")
                phase = .idle
                stopped = true
            }
        } else {
            phase = .list
            clickNext()
        }
    }

    private func eval(_ js: String, completion: ((String?) -> Void)?) {
        webView.evaluateJavaScript(js) { result, _ in
            completion?(result as? String)
        }
    }

    private func setStatus(_ s: String) {
        DispatchQueue.main.async { self.status = s }
    }

    // ===== WKUIDelegate: 拦截 target=_blank / window.open, 在当前页打开 =====
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }

    // ===== JS 弹窗处理 =====
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        completionHandler(true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        completionHandler(defaultText)
    }

    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        if m.name == "log" { setStatus(m.body as? String ?? "") }
    }
}
