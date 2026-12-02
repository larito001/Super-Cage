// In-memory design preview. Compiled only for the simulator; never pairs a host.
#if targetEnvironment(simulator)
import SwiftUI
import WebKit

enum SimulatorWorkspacePreview {
    final class Preview: NSObject, WKURLSchemeHandler, WKNavigationDelegate {
        weak var model: ConnectionModel?
        let origin: URL

        init(model: ConnectionModel, origin: URL) {
            self.model = model
            self.origin = origin
        }

        func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
            guard let url = urlSchemeTask.request.url,
                  let root = Bundle.main.url(forResource: "mobile-ui", withExtension: nil) else { return }
            let file = root.appendingPathComponent(url.path == "/" ? "mobile.html" : String(url.path.dropFirst())).standardizedFileURL
            guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else {
                urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist)); return
            }
            let ext = file.pathExtension.lowercased()
            let types: [String: String] = [
                "html": "text/html", "js": "text/javascript", "mjs": "text/javascript",
                "css": "text/css", "json": "application/json", "svg": "image/svg+xml",
                "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg",
                "webp": "image/webp", "woff2": "font/woff2",
            ]
            let textTypes: Set<String> = ["html", "js", "mjs", "css", "json", "svg"]
            urlSchemeTask.didReceive(URLResponse(
                url: url,
                mimeType: types[ext] ?? "application/octet-stream",
                expectedContentLength: data.count,
                textEncodingName: textTypes.contains(ext) ? "utf-8" : nil
            ))
            urlSchemeTask.didReceive(data)
            urlSchemeTask.didFinish()
        }

        func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url, action.targetFrame?.isMainFrame == true else {
                decisionHandler(.cancel); return
            }
            if url.absoluteString == "cage://home" {
                model?.leaveWorkspace()
                decisionHandler(.cancel)
                return
            }
            decisionHandler(url.scheme == origin.scheme ? .allow : .cancel)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.load(URLRequest(url: origin))
        }
    }

    static func makeWebView(model: ConnectionModel, id: String) -> (web: WKWebView, delegate: Preview) {
        let origin = URL(string: "cage-preview://app/")!
        let delegate = Preview(model: model, origin: origin)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.applicationNameForUserAgent = MobileLocale.webUserAgent
        config.setURLSchemeHandler(delegate, forURLScheme: "cage-preview")
        config.userContentController.add(DeviceWebBridge(model: model, id: id, origin: origin), name: "cageDevices")
        config.userContentController.addUserScript(WKUserScript(source: fixture, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let view = WKWebView(frame: .zero, configuration: config)
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.navigationDelegate = delegate
        view.load(URLRequest(url: origin))
        return (view, delegate)
    }

    static let fixture = #"""
    (() => {
      const projects = [{name: "SuperCage", path: "/示例项目/supercage"}, {name: "个人网站", path: "/示例项目/website"}];
      const providers = [
        {id: "claude", name: "Claude", binary: "claude", web_url: "https://claude.ai/", browser_space: "claude", desktop: "Claude Desktop", mobile_chat: true},
        {id: "antigravity", name: "Antigravity", binary: "agy", web_url: "https://antigravity.google/", browser_space: "antigravity", desktop: "Antigravity Desktop", mobile_chat: false},
        {id: "codex", name: "Codex", binary: "codex", web_url: "https://chatgpt.com/", browser_space: "codex", desktop: "Codex Desktop", mobile_chat: false}
      ];
      const desktopInstances = [
        {id: "default", provider: "claude", label: "Claude Desktop", running: true},
        {id: "preview-antigravity", provider: "antigravity", label: "Antigravity", running: false},
        {id: "preview-codex", provider: "codex", label: "Codex", running: false}
      ];
      const browserSpaces = [
        {id: "claude", label: "Claude.ai", url: "https://claude.ai/"},
        {id: "antigravity", label: "Antigravity", url: "https://antigravity.google/"},
        {id: "codex", label: "Codex", url: "https://chatgpt.com/"}
      ];
      let sequence = 0;
      const uuid = () => "preview-" + (++sequence);
      if (!crypto.randomUUID) crypto.randomUUID = uuid;
      const snapshot = (id, workspace, title, turns = [], extra = {}) => ({
        id, workspace, title, provider: "claude", turns,
        revision: 1, generation: "simulator-preview", updated_at: new Date().toISOString(), ...extra
      });
      const sessions = [
        snapshot("preview-ui", projects[0].path, "检查移动端界面", [{id: "turn-ui", prompt: "帮我检查移动端的布局和侧栏。",
          text: "这里是 SuperCage 示例会话，可以查看消息排版、输入框、项目切换以及三平台浏览器与桌面入口。\n\n你也可以新建会话，输入一条消息查看交互效果。", status: "completed"}]),
        snapshot("preview-approval", projects[0].path, "工具审批示例", [{id: "turn-approval", prompt: "查看项目目录。", text: "需要确认以下工具调用。",
          status: "running", approval: {id: "approval-demo", tool: "Bash", input: {command: "ls -la", description: "查看示例项目文件"}}}]),
        snapshot("preview-website", projects[1].path, "调整首页排版", [{id: "turn-website", prompt: "看看首页标题的间距。",
          text: "这是第二个项目的示例会话。", status: "completed"}])
      ];
      const archived = [
        snapshot("preview-archived", projects[0].path, "已归档的旧会话", [{id: "turn-old", prompt: "整理三端适配清单。",
          text: "这是已归档会话示例，可测试恢复或删除。", status: "completed"}], {archived: true})
      ];
      const json = (value, status = 200) => new Response(JSON.stringify(value), {status, headers: {"Content-Type": "application/json"}});
      const plain = (text, status) => new Response(text, {status, headers: {"Content-Type": "text/plain; charset=utf-8"}});

      window.fetch = async (input, options = {}) => {
        const url = new URL(typeof input === "string" ? input : input.url, location.href);
        const body = options.body ? JSON.parse(options.body) : null;

        if (url.pathname === "/api/mobile/desktop/instances") return json({instances: desktopInstances});
        if (url.pathname === "/api/mobile/browser/spaces") return json({spaces: browserSpaces});
        if (url.pathname === "/api/mobile/browser/favorites") return json({folders: [], items: []});
        if (url.pathname === "/api/mobile/browser/history") return json({items: []});
        if (url.pathname.startsWith("/api/mobile/browser/") || url.pathname.startsWith("/api/mobile/desktop/")) {
          return plain("模拟器预览未连接电脑，请用配对码连接主机以查看远程画面。", 503);
        }

        const path = url.pathname.replace("/api/mobile/cli", "");
        if (path === "/projects") {
          const host = window.__cageDevices?.devices.find(d => d.id === window.__cageDevices.current)?.name || "模拟器预览";
          return json({host, ready: true, projects, providers});
        }
        if (path === "/sessions" && !body) {
          const list = url.searchParams.get("archived") === "true" ? archived : sessions;
          return json({sessions: list});
        }
        if (path === "/sessions") {
          const created = snapshot(uuid(), body.workspace, "新会话");
          sessions.unshift(created);
          return json(created);
        }
        const parts = path.split("/");
        const id = decodeURIComponent(parts[2] || "");
        const action = parts[3] || "";
        let value = sessions.find(s => s.id === id) || archived.find(s => s.id === id);
        if (!value) return plain("示例会话不存在", 404);

        let mutated = false;
        if (action === "open" || action === "continue") {
          return json(value);
        } else if (action === "account") {
          return json({session: value, options: [], current: {id: "preview", label: "Simulator Preview"}, warning: ""});
        } else if (action === "media") {
          return plain("模拟器预览不包含本机媒体文件", 404);
        } else if (action === "metadata") {
          if (body?.title !== undefined) value.title = value.custom_title = body.title;
          if (body?.pinned !== undefined) value.pinned = body.pinned;
          value.metadata_set = true;
          mutated = true;
        } else if (action === "archive") {
          const index = sessions.indexOf(value);
          if (index >= 0) {
            sessions.splice(index, 1);
            value.archived = true;
            archived.unshift(value);
          }
          return json({ok: true});
        } else if (action === "restore") {
          const index = archived.indexOf(value);
          if (index >= 0) {
            archived.splice(index, 1);
            value.archived = false;
            sessions.unshift(value);
          }
          return json({ok: true});
        } else if (action === "purge") {
          const index = archived.indexOf(value);
          if (index >= 0) archived.splice(index, 1);
          return json({ok: true});
        } else if (action === "messages") {
          if (!value.custom_title) value.title = body.text.slice(0, 30);
          value.turns.push({id: body.request_id, prompt: body.text, status: "completed",
            text: "已收到示例消息。这是模拟器界面预览，没有连接电脑，也没有调用模型。"});
          mutated = true;
        } else if (action === "approval") {
          const turn = value.turns.at(-1);
          if (turn) {
            turn.status = "completed"; delete turn.approval;
            turn.text = body.allow ? "示例审批已允许。实际命令不会执行。" : "示例审批已拒绝。";
          }
          mutated = true;
        } else if (action === "stop") {
          const turn = value.turns.at(-1);
          if (turn) turn.status = "stopped";
          mutated = true;
        }
        if (mutated) {
          value.revision++;
          value.updated_at = new Date().toISOString();
        }
        return json(value);
      };
    })();
    """#
}
#endif
