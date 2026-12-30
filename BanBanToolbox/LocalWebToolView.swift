import SwiftUI
import WebKit

struct LocalWebToolView: View {
    let title: String
    let resource: String

    var body: some View {
        NavigationStack {
            WebTool(resource: resource)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            NotificationCenter.default.post(name: .reloadLocalWebTool, object: resource)
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel("重新加载")
                    }
                }
        }
    }
}

extension Notification.Name {
    static let reloadLocalWebTool = Notification.Name("reloadLocalWebTool")
}

struct WebTool: UIViewRepresentable {
    let resource: String

    func makeCoordinator() -> Coordinator { Coordinator(resource: resource) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        context.coordinator.load(into: webView)
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.reload(_:)),
            name: .reloadLocalWebTool,
            object: nil
        )
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
    }

    final class Coordinator: NSObject {
        let resource: String
        weak var webView: WKWebView?
        init(resource: String) { self.resource = resource }

        func load(into webView: WKWebView) {
            self.webView = webView
            guard let url = Bundle.main.url(forResource: resource, withExtension: "html") else {
                webView.loadHTMLString("<h2>资源文件缺失：\(resource).html</h2>", baseURL: nil)
                return
            }
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }

        @objc func reload(_ notification: Notification) {
            guard let requested = notification.object as? String, requested == resource else { return }
            if let webView { load(into: webView) }
        }
    }
}
