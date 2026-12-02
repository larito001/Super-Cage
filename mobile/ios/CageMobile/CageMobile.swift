import Foundation
import SwiftUI
import VisionKit
import AVFoundation
import UniformTypeIdentifiers
import WebKit

enum MobileLocale {
    static var isRussian: Bool {
        if let preferred = Bundle.main.preferredLocalizations.first?.lowercased(), !preferred.isEmpty {
            return preferred == "ru" || preferred.hasPrefix("ru-") || preferred.hasPrefix("ru_")
        }
        return Locale.preferredLanguages.first?.lowercased().hasPrefix("ru") == true
    }

    static var webUserAgent: String {
        isRussian ? "CageMobile/1 CageLocale/ru" : "CageMobile/1"
    }

    static func text(_ zh: String) -> String {
        isRussian ? (ru[zh] ?? zh) : zh
    }

    private static let ru: [String: String] = [
        "连接文件或指纹格式无效。": "Некорректный формат файла подключения или отпечатка.",
        "无法读取已保存的凭据，请解锁手机或重新导入连接文件。": "Не удалось прочитать сохранённые данные подключения. Разблокируйте телефон или импортируйте файл заново.",
        "无法读取已保存的连接，请解锁手机后重新打开。": "Не удалось прочитать сохранённое подключение. Разблокируйте телефон и откройте приложение снова.",
        "正在与电脑配对…": "Сопряжение с компьютером…",
        "请填写有效的 HTTPS 地址。": "Введите HTTPS-адрес ретранслятора без пути.",
        "中继设置已保存。": "Настройки ретранслятора сохранены.",
        "请填写有效的中继地址，核对电脑指纹后再保存。": "Укажите корректный адрес ретранслятора и сверьте отпечаток компьютера перед сохранением.",
        "填写内容与连接文件不一致，请重新核对。": "Данные отличаются от импортированного файла. Проверьте их ещё раз.",
        "无法安全保存主机，请解锁手机后重试。": "Не удалось сохранить компьютер. Разблокируйте телефон и повторите попытку.",
        "已保存这台电脑，可以重新连接。": "Компьютер сохранён. Можно подключаться повторно.",
        "已保存主机指纹。": "Отпечаток компьютера сохранён.",
        "已导入本次临时邀请。": "Временное приглашение импортировано.",
        "请与电脑上独立显示的指纹核对，再保存这台主机。": "Сверьте отпечаток с тем, что показан на компьютере, затем сохраните подключение.",
        "文件无效或临时邀请已过期，请重新导入。": "Файл недействителен или срок приглашения истёк. Импортируйте его заново.",
        "移除未完成，请解锁手机后重试。": "Не удалось завершить удаление. Разблокируйте телефон и повторите попытку.",
        "已忘记主机。": "Данные компьютера удалены.",
        "请先核对并保存这台主机。": "Сначала проверьте и сохраните этот компьютер.",
        "请导入连接文件或有效的临时邀请。": "Импортируйте файл подключения или действительное временное приглашение.",
        "临时邀请已过期，请重新连接或导入新邀请。": "Срок приглашения истёк. Подключитесь заново или импортируйте новое.",
        "安装包缺少工作台资源。": "В сборке отсутствуют ресурсы рабочей области.",
        "正在验证电脑并连接…": "Проверка компьютера и подключение…",
        "已连接电脑": "Подключённый компьютер",
        "设备连接已失效，请重新连接。": "Подключение устройства истекло. Подключитесь снова.",
        "正在恢复与电脑的连接…": "Восстановление подключения к компьютеру…",
        "部分设备的连接已失效，请重新连接。": "Связь с частью устройств потеряна. Подключитесь снова.",
        "我的电脑 · 模拟器预览": "Мой компьютер · Предпросмотр",
        "Linux 工作站 · 模拟器预览": "Рабочая станция Linux · Предпросмотр",
        "请扫描电脑「设置 → 远程连接」中的 SuperCage 配对二维码": "Отсканируйте QR-код SuperCage\nСоздайте его в разделе «Настройки → Удалённое подключение» на компьютере",
        "将 SuperCage 配对二维码放入框内\n在电脑「设置 → 远程连接」中生成": "Наведите рамку на QR-код SuperCage\nСоздайте его в разделе «Настройки → Удалённое подключение» на компьютере",
        "连接你的电脑": "Подключите компьютер",
        "模拟器预览 · 即将进入示例工作台": "Предпросмотр симулятора · Открытие демо-рабочей области",
        "仅识别 SuperCage 配对码": "Подходят только QR-коды сопряжения SuperCage",
        "连接电脑": "Подключить компьютер",
        "在电脑的 SuperCage 设置中打开「远程连接」，生成配对二维码或复制配对码。": "Откройте «Удалённое подключение» в настройках SuperCage на компьютере и создайте QR-код или скопируйте код сопряжения.",
        "相机暂不可用，请检查相机权限或使用配对码。": "Камера недоступна. Проверьте разрешение камеры или введите код сопряжения.",
        "扫码连接": "Сканировать QR-код",
        "使用配对码": "Использовать код сопряжения",
        "重新连接": "Подключиться снова",
        "已连接设备": "Подключённые устройства",
        "长按设备可取消连接": "Чтобы отключиться, нажмите и удерживайте название компьютера",
        "取消连接": "Отключиться",
        "粘贴电脑上的一次性配对码": "Вставьте одноразовый код сопряжения с компьютера",
        "配对码": "Код сопряжения",
        "取消连接？": "Отключиться?",
        "将关闭这台设备的连接。已保存的配对信息会保留。": "Подключение к этому устройству будет закрыто. Сопряжение сохранится.",
        "保留连接": "Оставить",
        "无法读取二维码，请重试或使用配对码。": "Не удалось распознать QR-код. Повторите попытку или введите код вручную.",
        "扫描电脑二维码": "Сканирование QR-кода",
        "取消": "Отмена",
        "跟随系统": "Как в системе",
        "浅色": "Светлая",
        "深色": "Тёмная",
        "外观": "Внешний вид",
        "主题": "Тема",
        "电脑连接": "Удалённое подключение",
        "已归档会话": "Архив сеансов",
        "中继设置": "Настройки ретранслятора",
        "使用自建中继": "Использовать свой ретранслятор",
        "自建 VPS 的 HTTPS 地址": "HTTPS-адрес ретранслятора",
        "SuperCage 官方中继": "Официальный ретранслятор SuperCage",
        "保存中继设置": "Сохранить настройки ретранслятора",
        "指纹与连接文件": "Данные подключения",
        "模拟器测试身份的指纹": "Отпечаток тестового ключа симулятора",
        "这台手机的指纹": "Отпечаток ключа телефона",
        "复制手机指纹": "Скопировать отпечаток телефона",
        "手机指纹已复制": "Отпечаток телефона скопирован",
        "导入连接文件": "Импортировать файл подключения",
        "电脑指纹 sha256:…": "Отпечаток компьютера sha256:…",
        "已核对电脑指纹": "Я сверил отпечаток с компьютером",
        "保存已核对的主机": "Сохранить подключение",
        "连接工作台": "Подключиться к рабочей области",
        "忘记主机": "Забыть компьютер",
        "关于": "О приложении",
        "版本": "Версия",
        "设置": "Настройки",
        "忘记主机？": "Забыть компьютер?",
        "将移除这台电脑的地址、指纹和重连凭据。": "Удалить адрес, отпечаток и данные для повторного подключения к этому компьютеру?",
    ]
}

private var simulatorPreviewEnabled: Bool {
    #if targetEnvironment(simulator)
    return true
    #else
    return false
    #endif
}

struct ConnectedDevice: Identifiable {
    let id: String
    var name: String
    let host: Host?
    let connection: CMConnection?
    let webView: WKWebView
}

final class DeviceWebBridge: NSObject, WKScriptMessageHandler {
    weak var model: ConnectionModel?
    let id: String
    let origin: URL
    init(model: ConnectionModel, id: String, origin: URL) {self.model = model; self.id = id; self.origin = origin}
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let model, model.devices.contains(where: {$0.id == id && $0.webView === message.webView}),
              message.frameInfo.isMainFrame, let url = message.frameInfo.request.url,
              url.scheme == origin.scheme, url.host == origin.host, url.port == origin.port,
              let body = message.body as? [String: Any], let action = body["action"] as? String else {return}
        if action == "name" {
            if let name = body["name"] as? String {model.nameDevice(id, name)}
            return
        }
        guard model.showingWorkspace, model.selectedDeviceID == id else {return}
        if action == "home" {model.leaveWorkspace()}
    }
}

final class ConnectionModel: ObservableObject {

    @Published var relay = CMConnection.defaultRelay()
    @Published var pin = ""
    @Published var fingerprint = ""
    @Published var verified = false
    @Published var hasInvitation = false
    @Published var hasSaved = false
    @Published var needsTrust = false
    @Published var status = ""
    @Published var connecting = false
    @Published var session: CMConnection?
    @Published var devices: [ConnectedDevice] = []
    @Published var selectedDeviceID: String?
    @Published var showingWorkspace = false
    var selectedDevice: ConnectedDevice? {devices.first {$0.id == selectedDeviceID}}

    private var invitation: Invitation?
    private var imported: HostAccess?
    private var trusted: Host?
    private var generation = 0
    private var openArchivedAfterConnect = false
    private let trustKey = "independently-verified-host-v1"
    private let linkQueue = DispatchQueue(label: "CageMobile.connection")
    var canForget: Bool { trusted != nil }
    var canConnect: Bool { !connecting && !needsTrust && !fingerprint.isEmpty && (hasInvitation || hasSaved) }

    init() {
        if let data = UserDefaults.standard.data(forKey: trustKey), let host = try? JSONDecoder().decode(Host.self, from: data) {
            trusted = host; relay = host.relay; pin = host.pin
        }
        do {
            if let saved = try HostKeychain.read() {
                trusted = saved.host; relay = saved.host.relay; pin = saved.host.pin; hasSaved = true
            }
        } catch {
            status = MobileLocale.text("无法读取已保存的连接，请解锁手机后重新打开。")
        }
        if let selected = UserDefaults.standard.string(forKey:"preferred-relay") {relay = selected}
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let value = try CMConnection.deviceFingerprint()
                DispatchQueue.main.async { self.fingerprint = value }
            } catch {
                DispatchQueue.main.async { self.status = error.localizedDescription }
            }
        }
    }
    deinit {
        for device in devices {
            device.webView.stopLoading()
            device.webView.navigationDelegate = nil
            device.webView.configuration.userContentController.removeScriptMessageHandler(forName: "cageDevices")
            if let connection = device.connection {
                linkQueue.async { connection.close() }
            }
        }
    }
    func pair(code: String) {
        guard !connecting else {return}
        connecting = true; generation += 1
        let attempt = generation
        let address = UserDefaults.standard.string(forKey: "preferred-relay") ?? trusted?.relay ?? CMConnection.defaultRelay()
        status = MobileLocale.text("正在与电脑配对…")
        linkQueue.async {
            let result = Result { () throws -> HostAccess in
                let data = Data(try CMConnection.pair(code: code, relay: address).utf8)
                guard case .persistent(let access) = try ConnectionFile.parse(data) else {throw InputError.invalid}
                return access
            }
            DispatchQueue.main.async {
                guard attempt == self.generation else {return}
                self.connecting = false
                do {
                    let saved = try result.get()
                    try HostKeychain.write(saved)
                    UserDefaults.standard.set(saved.host.relay,forKey:"preferred-relay")
                    self.trusted = saved.host; self.pin = saved.host.pin; self.relay = saved.host.relay
                    self.imported = nil; self.invitation = nil; self.hasInvitation = false
                    self.hasSaved = true; self.needsTrust = false; self.verified = false
                    let hostID = saved.host.relay + "|" + saved.host.pin
                    if self.devices.contains(where: {$0.id == hostID}) {self.disconnectDevice(hostID)}
                    self.connect()
                } catch { self.status = error.localizedDescription }
            }
        }
    }
    func saveRelay() {
        let input = relay.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let u = URLComponents(string: input), u.scheme?.lowercased() == "https",
              let host=u.host, !host.isEmpty, u.user==nil, u.password==nil, u.query==nil, u.fragment==nil,
              (u.path=="" || u.path=="/"), (1...65535).contains(u.port ?? 443) else {status = MobileLocale.text("请填写有效的 HTTPS 地址。"); return}
        relay=input.hasSuffix("/") ? String(input.dropLast()) : input
        UserDefaults.standard.set(relay,forKey:"preferred-relay")
        status = MobileLocale.text("中继设置已保存。")
    }
    func saveTrust() {
        guard verified, let host = try? Host(relay: relay, pin: pin), let data = try? JSONEncoder().encode(host) else {
            status = MobileLocale.text("请填写有效的中继地址，核对电脑指纹后再保存。"); return
        }
        do {
            if let record = imported {
                guard record.host == host else { status = MobileLocale.text("填写内容与连接文件不一致，请重新核对。"); return }
                try HostKeychain.write(record)
                hasSaved = true
            } else if trusted != host {
                hasSaved = try HostKeychain.read(host: host) != nil
            }
        } catch { status = MobileLocale.text("无法安全保存主机，请解锁手机后重试。"); return }
        trusted = host; UserDefaults.standard.set(host.relay,forKey:"preferred-relay"); UserDefaults.standard.set(data, forKey: trustKey); verified = false
        imported = nil; needsTrust = false
        status = hasSaved ? MobileLocale.text("已保存这台电脑，可以重新连接。") : MobileLocale.text("已保存主机指纹。")
    }
    func loadInvitation(_ file: URL) {
        invitation = nil; imported = nil; needsTrust = false; hasInvitation = false; verified = false
        do {
            switch try ConnectionFile.load(file) {
            case .temporary(let room):
                invitation = room; hasInvitation = true; status = MobileLocale.text("已导入本次临时邀请。")
            case .persistent(let saved):
                imported = saved; needsTrust = true; relay = saved.host.relay; pin = saved.host.pin
                status = MobileLocale.text("请与电脑上独立显示的指纹核对，再保存这台主机。")
            }
        } catch { status = MobileLocale.text("文件无效或临时邀请已过期，请重新导入。") }
    }
    func forget() {
        let forgotten = trusted
        do { try HostKeychain.forget(host: forgotten) } catch { status = MobileLocale.text("移除未完成，请解锁手机后重试。"); return }
        if let forgotten {
            let id = forgotten.relay + "|" + forgotten.pin
            if devices.contains(where: { $0.id == id }) { disconnectDevice(id) }
        }
        UserDefaults.standard.removeObject(forKey: trustKey)
        imported = nil; invitation = nil; needsTrust = false; verified = false; hasInvitation = false
        if let next = try? HostKeychain.read() {
            trusted = next.host; relay = next.host.relay; pin = next.host.pin; hasSaved = true
        } else {
            trusted = nil; relay = UserDefaults.standard.string(forKey: "preferred-relay") ?? CMConnection.defaultRelay(); pin = ""; hasSaved = false
        }
        status = MobileLocale.text("已忘记主机。")
    }
    func connect() {
        connect(openArchived: false)
    }
    private func connect(openArchived: Bool) {
        guard !connecting, !needsTrust, let host = trusted else {
            status = MobileLocale.text("请先核对并保存这台主机。"); return
        }
        openArchivedAfterConnect = openArchived
        if let existing = devices.first(where: {$0.id == host.relay + "|" + host.pin}) {
            selectDevice(existing.id)
            if openArchivedAfterConnect {
                openArchivedAfterConnect = false
                existing.webView.evaluateJavaScript("window.dispatchEvent(new Event('cage-open-archives'))")
            }
            return
        }
        let item = invitation

        guard item != nil || hasSaved else { status = MobileLocale.text("请导入连接文件或有效的临时邀请。"); return }
        if let item, (item.expiry ?? .distantPast) <= Date() { invitation = nil; hasInvitation = false; status = MobileLocale.text("临时邀请已过期，请重新连接或导入新邀请。"); return }
        guard let directory = Bundle.main.url(forResource: "mobile-ui", withExtension: nil) else { status = MobileLocale.text("安装包缺少工作台资源。"); return }
        invitation = nil; hasInvitation = false; connecting = true; generation += 1
        let attempt = generation
        status = MobileLocale.text("正在验证电脑并连接…")
        linkQueue.async {
            let result = Result {
                if let item { return try CMConnection.connect(relay: host.relay, room: item.id, token: item.client_token, pin: host.pin, assets: directory.path) }
                guard let saved = try HostKeychain.read(host: host), saved.host == host else { throw InputError.unavailable }
                return try CMConnection.connectSaved(relay: host.relay, lookup: saved.lookup, pin: host.pin, assets: directory.path)
            }
            DispatchQueue.main.async {
                guard attempt == self.generation else {
                    if case .success(let old) = result { DispatchQueue.global().async { old.close() } }
                    return
                }
                self.connecting = false
                switch result {
                case .success(let session):
                    self.status = ""
                    if self.didBackground {
                        self.linkQueue.async { session.suspend() }
                    }
                    self.addDevice(session, host: host)
                case .failure(let error): self.status = error.localizedDescription
                }
            }
        }
    }
    func leaveWorkspace() {showingWorkspace = false}
    func openArchivedSessions() {
        if let device = selectedDevice {
            selectDevice(device.id)
            device.webView.evaluateJavaScript("window.dispatchEvent(new Event('cage-open-archives'))")
        } else {
            connect(openArchived: true)
        }
    }
    func selectDevice(_ id: String) {
        guard devices.contains(where: {$0.id == id}) else {return}
        selectedDeviceID = id; showingWorkspace = true
        session = selectedDevice?.connection
        publishDevices()
    }
    func nameDevice(_ id: String, _ value: String) {
        guard let index = devices.firstIndex(where: {$0.id == id}) else {return}
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, devices[index].name != name else {return}
        devices[index].name = String(name.prefix(120)); publishDevices()
    }
    private func addDevice(_ connection: CMConnection, host: Host) {
        let id = host.relay + "|" + host.pin
        var launch = connection.launchURL
        if openArchivedAfterConnect {
            var parts = URLComponents(url: launch, resolvingAgainstBaseURL: false)!
            parts.queryItems = (parts.queryItems ?? []) + [URLQueryItem(name: "page", value: "archived")]
            launch = parts.url!
            openArchivedAfterConnect = false
        }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.allowsInlineMediaPlayback = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.applicationNameForUserAgent = MobileLocale.webUserAgent
        let delegate = WorkspaceNavigation(model: self, origin: connection.launchURL, initialURL: launch)
        config.userContentController.add(DeviceWebBridge(model: self, id: id, origin: connection.launchURL), name: "cageDevices")
        config.userContentController.addUserScript(WKUserScript(source: deviceScript(id), injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let web = WKWebView(frame: .zero, configuration: config)
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = delegate
        // WKWebView holds its navigation delegate weakly.
        navigationDelegates[id] = delegate
        devices.append(ConnectedDevice(id: id, name: MobileLocale.text("已连接电脑"), host: host, connection: connection, webView: web))
        selectDevice(id)
        web.load(URLRequest(url: launch))
    }
    private var navigationDelegates: [String: WKNavigationDelegate] = [:]
    private func deviceScript(_ current: String) -> String {
        let value: [String: Any] = ["current": current, "devices": devices.map {["id": $0.id, "name": $0.name]}]
        let data = try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
        return "window.__cageDevices=" + String(decoding: data, as: UTF8.self) + ";window.dispatchEvent(new CustomEvent('cage-devices',{detail:window.__cageDevices}));"
    }
    func publishDevices() {
        for device in devices {
            let script = deviceScript(device.id)
            device.webView.configuration.userContentController.removeAllUserScripts()
            device.webView.configuration.userContentController.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            // The preview fixture is installed separately and must survive navigation/reloads.
            #if targetEnvironment(simulator)
            if device.connection == nil {
                device.webView.configuration.userContentController.addUserScript(WKUserScript(source: SimulatorWorkspacePreview.fixture, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            }
            #endif
            device.webView.evaluateJavaScript(script)
        }
    }
    func disconnectDevice(_ id: String) {
        guard let old = devices.first(where: {$0.id == id}) else {return}
        old.webView.stopLoading(); old.webView.navigationDelegate = nil
        old.webView.configuration.userContentController.removeScriptMessageHandler(forName: "cageDevices")
        devices.removeAll {$0.id == id}; navigationDelegates.removeValue(forKey: id)
        if selectedDeviceID == id {
            selectedDeviceID = devices.first?.id; session = selectedDevice?.connection
            if selectedDeviceID == nil {showingWorkspace = false}
        }
        if let connection = old.connection {linkQueue.async {connection.close()}}
        publishDevices()
    }
    func disconnect() {if let id = selectedDeviceID {disconnectDevice(id)}}
    func reconnect() {disconnect(); connect()}
    func reconnectSaved() {
        if let host = trusted {
            let id = host.relay + "|" + host.pin
            if devices.contains(where: {$0.id == id}) {disconnectDevice(id)}
        }
        connect()
    }
    private var didBackground = false
    private var lifecycleGeneration = 0
    private func connectSavedHost(_ host: Host) {
        guard !connecting,
              let directory = Bundle.main.url(forResource: "mobile-ui", withExtension: nil) else {
            status = MobileLocale.text("设备连接已失效，请重新连接。"); return
        }
        connecting = true; generation += 1
        let attempt = generation
        status = MobileLocale.text("正在恢复与电脑的连接…")
        linkQueue.async {
            let result = Result {
                guard let saved = try HostKeychain.read(host: host), saved.host == host else { throw InputError.unavailable }
                return try CMConnection.connectSaved(relay: host.relay, lookup: saved.lookup, pin: host.pin, assets: directory.path)
            }
            DispatchQueue.main.async {
                guard attempt == self.generation else {
                    if case .success(let old) = result { DispatchQueue.global().async { old.close() } }
                    return
                }
                self.connecting = false
                switch result {
                case .success(let session):
                    self.status = ""
                    if self.didBackground {
                        self.linkQueue.async { session.suspend() }
                    }
                    self.addDevice(session, host: host)
                case .failure(let error): self.status = error.localizedDescription
                }
            }
        }
    }
    func handleBackground() {
        didBackground = true
        lifecycleGeneration += 1
        let connections = devices.compactMap(\.connection)
        guard !connections.isEmpty else {return}
        var taskID = UIBackgroundTaskIdentifier.invalid
        taskID = UIApplication.shared.beginBackgroundTask(withName: "CageMobile.suspend") {
            if taskID != .invalid {
                UIApplication.shared.endBackgroundTask(taskID)
                taskID = .invalid
            }
        }
        linkQueue.async {
            for connection in connections {connection.suspend()}
            DispatchQueue.main.async {
                if taskID != .invalid {
                    UIApplication.shared.endBackgroundTask(taskID)
                    taskID = .invalid
                }
            }
        }
    }
    func handleForeground() {
        guard didBackground else {return}
        didBackground = false
        lifecycleGeneration += 1
        let lifecycle = lifecycleGeneration
        let snapshot = devices
        guard !snapshot.isEmpty else {return}
        linkQueue.async {
            for device in snapshot {
                guard let connection = device.connection else {continue}
                let ok = connection.resume()
                DispatchQueue.main.async {
                    guard self.lifecycleGeneration == lifecycle, !self.didBackground else {return}
                    guard let current = self.devices.first(where: {$0.id == device.id}),
                          current.connection === connection else {return}
                    if ok {
                        current.webView.evaluateJavaScript("window.dispatchEvent(new Event('online'))")
                    } else {
                        let wasSelected = (self.selectedDeviceID == device.id && self.showingWorkspace)
                        self.disconnectDevice(device.id)
                        if wasSelected, let host = device.host, (try? HostKeychain.read(host: host)) != nil {
                            self.connectSavedHost(host)
                        } else {
                            self.status = MobileLocale.text("部分设备的连接已失效，请重新连接。")
                        }
                    }
                }
            }
        }
    }
    func startPreview() {
        #if targetEnvironment(simulator)
        for (id, name) in [("preview-mac", MobileLocale.text("我的电脑 · 模拟器预览")), ("preview-linux", MobileLocale.text("Linux 工作站 · 模拟器预览"))] {
            if !devices.contains(where: {$0.id == id}) {
                let preview = SimulatorWorkspacePreview.makeWebView(model: self, id: id)
                devices.append(ConnectedDevice(id: id, name: name, host: nil, connection: nil, webView: preview.web))
                navigationDelegates[id] = preview.delegate
            }
        }
        selectDevice("preview-mac")
        #endif
    }
}

private final class WorkspaceNavigation: NSObject, WKNavigationDelegate {
    weak var model: ConnectionModel?
    let origin: URL
    let initialURL: URL
    init(model: ConnectionModel, origin: URL, initialURL: URL) {
        self.model = model
        self.origin = origin
        self.initialURL = initialURL
    }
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
        guard url.scheme == origin.scheme, url.host == origin.host, url.port == origin.port,
              url.user == nil, url.password == nil else {
            decisionHandler(.cancel); return
        }
        decisionHandler(.allow)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.load(URLRequest(url: webView.url ?? initialURL))
    }
}

private struct Workspace: UIViewRepresentable {
    let webView: WKWebView
    let theme: CageTheme
    private static let surfaceColor = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 25.0 / 255.0, green: 26.0 / 255.0, blue: 24.0 / 255.0, alpha: 1.0)
            : UIColor(red: 246.0 / 255.0, green: 246.0 / 255.0, blue: 243.0 / 255.0, alpha: 1.0)
    }
    private func applyAppearance(_ view: WKWebView) {
        view.overrideUserInterfaceStyle = theme.interfaceStyle
        view.isOpaque = false
        view.backgroundColor = Self.surfaceColor
        view.scrollView.backgroundColor = Self.surfaceColor
    }
    func makeUIView(context: Context) -> WKWebView {
        applyAppearance(webView)
        return webView
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        applyAppearance(view)
    }
}

private enum CageStyle {
    static let paper = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.075, alpha: 1) : UIColor(red: 0.982, green: 0.978, blue: 0.967, alpha: 1)
    })
    static let ink = Color(uiColor: .label)
    static let inverse = Color(uiColor: .systemBackground)
}

private struct CageButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(enabled ? (configuration.isPressed ? 0.9 : 1) : 0.5)
    }
}

private struct ActionLabel: View {
    let title: String
    let symbol: String
    var primary = true
    var height: CGFloat = 52
    var body: some View {
        Label(title, systemImage: symbol)
            .font(.headline).frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(primary ? CageStyle.inverse : CageStyle.ink)
            .background(primary ? CageStyle.ink : Color(uiColor: .secondarySystemFill),
                        in: RoundedRectangle(cornerRadius: 16))
            .contentShape(Rectangle())
    }
}

private struct QRScanner: UIViewControllerRepresentable {
    @Binding var hint: String
    let result: (String?) -> Void
    final class Delegate: NSObject, DataScannerViewControllerDelegate {
        let result: (String?) -> Void
        var hint: Binding<String>
        var finished = false
        init(_ result: @escaping (String?) -> Void, hint: Binding<String>) {self.result = result; self.hint = hint}
        private func handle(_ items: [RecognizedItem], in scanner: DataScannerViewController) {
            guard !finished else {return}
            var sawInvalidQR = false
            for case .barcode(let barcode) in items {
                guard let code = barcode.payloadStringValue else {continue}
                if code.hasPrefix("CAGE1:"), code.utf8.count <= 4096 {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    finished = true; scanner.stopScanning(); result(code); return
                }
                sawInvalidQR = true
            }
            let invalidHint = MobileLocale.text("请扫描电脑「设置 → 远程连接」中的 SuperCage 配对二维码")
            if sawInvalidQR, hint.wrappedValue != invalidHint {
                hint.wrappedValue = invalidHint
            }
        }
        func dataScanner(_ scanner: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
            handle(allItems, in: scanner)
        }
        func dataScanner(_ scanner: DataScannerViewController, didUpdate items: [RecognizedItem], allItems: [RecognizedItem]) {
            handle(allItems, in: scanner)
        }
        func dataScanner(_ scanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            if !finished {finished = true; result(nil)}
        }
    }
    func makeCoordinator() -> Delegate { Delegate(result, hint: $hint) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])],
                                                qualityLevel: .accurate,
                                                recognizesMultipleItems: true,
                                                isPinchToZoomEnabled: true,
                                                isGuidanceEnabled: false,
                                                isHighlightingEnabled: false)
        scanner.delegate = context.coordinator
        DispatchQueue.main.async {
            guard !context.coordinator.finished, !scanner.isScanning else {return}
            do { try scanner.startScanning() } catch {context.coordinator.finished = true; result(nil)}
        }
        return scanner
    }
    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        guard !context.coordinator.finished, !scanner.isScanning, scanner.view.window != nil else {return}
        try? scanner.startScanning()
    }
    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Delegate) {coordinator.finished = true; scanner.stopScanning()}
}

private struct FinderMask: Shape {
    let box: CGRect
    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(in: box, cornerSize: CGSize(width: 18, height: 18))
        return path
    }
}
private struct FinderCorners: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x in [CGFloat(0), CGFloat(1)] {for y in [CGFloat(0), CGFloat(1)] {
            var corner = Path()
            corner.move(to: CGPoint(x: 0, y: 30)); corner.addLine(to: CGPoint(x: 0, y: 18))
            corner.addQuadCurve(to: CGPoint(x: 18, y: 0), control: .zero); corner.addLine(to: CGPoint(x: 30, y: 0))
            let transform = CGAffineTransform(a: x == 0 ? 1 : -1, b: 0, c: 0, d: y == 0 ? 1 : -1, tx: x * rect.width, ty: y * rect.height)
            path.addPath(corner, transform: transform)
        }}
        return path
    }
}
private struct QRScannerScreen: View {
    let result: (String?) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hint = MobileLocale.text("将 SuperCage 配对二维码放入框内\n在电脑「设置 → 远程连接」中生成")
    private let accent = Color(red: 0.91, green: 0.72, blue: 0.62)
    private let sweepPeriod: TimeInterval = 2.4
    var body: some View {
        GeometryReader { geometry in
            let side = max(96, min(280, min(geometry.size.width - 56, geometry.size.height - 190)))
            let box = CGRect(x: (geometry.size.width - side) / 2, y: 24 + max(0, (geometry.size.height - 190 - side) / 2), width: side, height: side)
            ZStack(alignment: .bottom) {
                #if targetEnvironment(simulator)
                Color(white: 0.15)
                Image(systemName: "qrcode").resizable().interpolation(.none).scaledToFit()
                    .foregroundStyle(.white.opacity(0.8)).frame(width: side * 0.65, height: side * 0.65)
                    .position(x: box.midX, y: box.midY).accessibilityHidden(true)
                #else
                QRScanner(hint: $hint, result: result)
                #endif
                FinderMask(box: box).fill(Color(red: 0.08, green: 0.09, blue: 0.09).opacity(0.72), style: FillStyle(eoFill: true))
                    .allowsHitTesting(false)
                RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.45), lineWidth: 1)
                    .frame(width: side, height: side).position(x: box.midX, y: box.midY)
                    .allowsHitTesting(false)
                FinderCorners().stroke(accent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: side, height: side).position(x: box.midX, y: box.midY)
                    .allowsHitTesting(false)
                TimelineView(.animation(paused: reduceMotion)) { timeline in
                    let cycle = sweepPeriod * 2
                    let elapsed = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
                    let normalized = elapsed < 0 ? elapsed + cycle : elapsed
                    let progress = reduceMotion ? 0.5 : (normalized <= sweepPeriod ? normalized / sweepPeriod : (cycle - normalized) / sweepPeriod)
                    let travel = max(0, side - 48)
                    ZStack(alignment: .top) {
                        Color.clear
                        VStack(spacing: 0) {
                            LinearGradient(colors: [accent.opacity(0), accent.opacity(0.22)], startPoint: .top, endPoint: .bottom).frame(height: 26)
                            Capsule().fill(accent).frame(height: 2)
                        }.frame(width: max(0, side - 24))
                            .offset(y: 24 + travel * progress - 26)
                    }
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .position(x: box.midX, y: box.midY)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                VStack(spacing: 12) {
                    Text(MobileLocale.text("连接你的电脑")).font(.title2.bold())
                    Text(hint).font(.subheadline).foregroundStyle(.white.opacity(0.88)).multilineTextAlignment(.center)
                    Text(simulatorPreviewEnabled ? MobileLocale.text("模拟器预览 · 即将进入示例工作台") : MobileLocale.text("仅识别 SuperCage 配对码"))
                        .font(.caption).foregroundStyle(.white.opacity(0.6))
                }.foregroundStyle(.white).padding(.horizontal, 24).padding(.bottom, 24).allowsHitTesting(false).accessibilityElement(children: .combine)
            }.background(Color.black)
                .task {
                    #if targetEnvironment(simulator)
                    do {try await Task.sleep(for: .seconds(2))} catch {return}
                    result(nil)
                    #endif
                }
        }.toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Color(red: 0.08, green: 0.09, blue: 0.09), for: .navigationBar).toolbarBackground(.visible, for: .navigationBar)
    }
}

private struct ConnectionSheet: View {
    @ObservedObject var model: ConnectionModel
    let previewConnected: () -> Void
    @State private var manual = false
    @State private var scanning = false
    @State private var disconnecting: ConnectedDevice?
    @State private var previewScanned = false
    @State private var code = ""
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Image("PairDevices").resizable().scaledToFit().frame(maxWidth: .infinity)
                        .frame(height: 150).accessibilityHidden(true)
                    Text(MobileLocale.text("连接电脑")).font(.title.bold())
                    Text(MobileLocale.text("在电脑的 SuperCage 设置中打开「远程连接」，生成配对二维码或复制配对码。"))
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        .padding(.bottom, 10)
                    Button {
                        Task { @MainActor in
                            if simulatorPreviewEnabled {scanning = true; return}
                            guard DataScannerViewController.isSupported,
                                  await AVCaptureDevice.requestAccess(for: .video),
                                  DataScannerViewController.isAvailable else {
                                model.status = MobileLocale.text("相机暂不可用，请检查相机权限或使用配对码。"); return
                            }
                            scanning = true
                        }
                    } label: {ActionLabel(title: MobileLocale.text("扫码连接"), symbol: "qrcode.viewfinder")}
                    Button {manual = true} label: {ActionLabel(title: MobileLocale.text("使用配对码"), symbol: "key", primary: false)}
                    if model.hasSaved || model.hasInvitation {
                        Button(MobileLocale.text("重新连接"), action: model.reconnectSaved).frame(minHeight: 44).disabled(!model.canConnect)
                    }
                    if !model.devices.isEmpty {
                        Divider().padding(.vertical, 8)
                        Text(MobileLocale.text("已连接设备")).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                        Text(MobileLocale.text("长按设备可取消连接")).font(.footnote).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(model.devices) {device in
                            Button {if disconnecting == nil {model.selectDevice(device.id)}} label: {
                                HStack {Image(systemName: "desktopcomputer"); Text(device.name); Spacer(); Image(systemName: "chevron.right")}
                                    .frame(minHeight: 48).contentShape(Rectangle())
                            }
                            .simultaneousGesture(LongPressGesture().onEnded { _ in disconnecting = device })
                            .accessibilityAction(named: Text(MobileLocale.text("取消连接"))) {disconnecting = device}
                        }
                    }
                    status
                }.padding(24).frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
            }.background(CageStyle.paper).buttonStyle(CageButtonStyle())
                .navigationDestination(isPresented: $manual) {
                    Form {
                        Section {
                            SecureField(MobileLocale.text("粘贴电脑上的一次性配对码"), text: $code)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                            Button(MobileLocale.text("连接电脑")) {model.pair(code: code); code = ""}
                                .accessibilityIdentifier("redeem-pair-code")
                                .disabled(code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.connecting)
                        }
                        if !model.status.isEmpty {Section {status}}
                    }.buttonStyle(.automatic).navigationTitle(MobileLocale.text("配对码"))
                }
                .sheet(item: $disconnecting) {device in
                    VStack(spacing: 20) {
                        Text(MobileLocale.text("取消连接？")).font(.title2.bold())
                        Text(device.name).foregroundStyle(.secondary)
                        Text(MobileLocale.text("将关闭这台设备的连接。已保存的配对信息会保留。"))
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button(MobileLocale.text("取消连接"), role: .destructive) {
                            model.disconnectDevice(device.id)
                            disconnecting = nil
                        }.frame(maxWidth: .infinity, minHeight: 48)
                        Button(MobileLocale.text("保留连接")) {disconnecting = nil}.frame(minHeight: 44)
                    }.buttonStyle(.automatic).padding(24).presentationDetents([.height(300)]).presentationDragIndicator(.visible)
                }
                .sheet(isPresented: $scanning, onDismiss: {
                    if previewScanned {previewScanned = false; previewConnected()}
                }) {
                    NavigationStack {
                        QRScannerScreen { result in
                            scanning = false
                            if simulatorPreviewEnabled {previewScanned = true}
                            else if let result {model.pair(code: result)}
                            else {model.status = MobileLocale.text("无法读取二维码，请重试或使用配对码。")}
                        }.navigationTitle(MobileLocale.text("扫描电脑二维码")).navigationBarTitleDisplayMode(.inline)
                        .toolbar {Button(MobileLocale.text("取消")) {scanning = false}}
                    }
                }
        }.disabled(model.connecting).interactiveDismissDisabled(model.connecting)
            .presentationDetents([.fraction(0.72), .large]).presentationDragIndicator(.visible)
    }
    @ViewBuilder private var status: some View {
        if !model.status.isEmpty {
            Text(model.status).font(.footnote).foregroundStyle(.secondary)
                .accessibilityAddTraits(.updatesFrequently)
        }
    }
}

private enum CageTheme: String, CaseIterable {
    case system, light, dark

    static func fromStorage(_ raw: String) -> CageTheme {
        switch raw {
        case "light", "浅色": return .light
        case "dark", "深色": return .dark
        default: return .system
        }
    }

    var label: String {
        switch self {
        case .system: return MobileLocale.text("跟随系统")
        case .light: return MobileLocale.text("浅色")
        case .dark: return MobileLocale.text("深色")
        }
    }

    var scheme: ColorScheme? {
        switch self {case .system: return nil; case .light: return .light; case .dark: return .dark}
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {case .system: return .unspecified; case .light: return .light; case .dark: return .dark}
    }
}

private struct SettingsScreen: View {
    @ObservedObject var model: ConnectionModel
    @Binding var theme: CageTheme
    let connect: () -> Void
    @State private var relaySettings = false
    @State private var advanced = false
    @State private var themes = false
    @State private var picking = false
    @State private var confirmingForget = false

    private var appVersionLabel: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        if short.isEmpty { return build }
        return build.isEmpty ? short : "\(short) (\(build))"
    }

    var body: some View {
        Form {
            Section(MobileLocale.text("外观")) {
                DisclosureGroup(isExpanded: $themes) {
                    ForEach(CageTheme.allCases, id: \.self) {option in
                        Button {
                            theme = option; themes = false
                        } label: {
                            HStack {Text(option.label); Spacer(); if theme == option {Image(systemName: "checkmark")}}
                                .frame(minHeight: 44).contentShape(Rectangle())
                        }.accessibilityAddTraits(theme == option ? .isSelected : [])
                    }
                } label: {
                    HStack {
                        Label(MobileLocale.text("主题"), systemImage: "circle.lefthalf.filled")
                        Spacer(); Text(theme.label).foregroundStyle(.secondary)
                    }
                }
            }
            Section(MobileLocale.text("电脑连接")) {
                Button(MobileLocale.text("已归档会话"), action: model.openArchivedSessions)
                    .disabled(model.selectedDevice == nil && !model.canConnect)
                DisclosureGroup(MobileLocale.text("中继设置"), isExpanded: $relaySettings) {
                    Toggle(MobileLocale.text("使用自建中继"), isOn: Binding(get: {model.relay != CMConnection.defaultRelay()},
                                                     set: {model.relay = $0 ? "" : CMConnection.defaultRelay()}))
                        .tint(.green)
                    if model.relay != CMConnection.defaultRelay() {
                        TextField(MobileLocale.text("自建 VPS 的 HTTPS 地址"), text: $model.relay)
                            .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    } else {Text(MobileLocale.text("SuperCage 官方中继")).foregroundStyle(.secondary)}
                    Button(MobileLocale.text("保存中继设置"), action: model.saveRelay)
                }
                DisclosureGroup(MobileLocale.text("指纹与连接文件"), isExpanded: $advanced) {
                    Text(CMConnection.usesSimulatorIdentity ? MobileLocale.text("模拟器测试身份的指纹") : MobileLocale.text("这台手机的指纹")).font(.headline)
                    Text(model.fingerprint).font(.caption.monospaced()).textSelection(.enabled)
                    Button(MobileLocale.text("复制手机指纹")) {UIPasteboard.general.string = model.fingerprint; model.status = MobileLocale.text("手机指纹已复制")}
                        .disabled(model.fingerprint.isEmpty)
                    Button(MobileLocale.text("导入连接文件")) {picking = true}
                    TextField(MobileLocale.text("电脑指纹 sha256:…"), text: $model.pin).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Toggle(MobileLocale.text("已核对电脑指纹"), isOn: $model.verified).tint(.green)
                    Button(MobileLocale.text("保存已核对的主机"), action: model.saveTrust).disabled(!model.verified)
                    if model.hasInvitation || model.hasSaved {Button(MobileLocale.text("连接工作台"), action: connect).disabled(!model.canConnect)}
                }
                if model.canForget {Button(MobileLocale.text("忘记主机"), role: .destructive) {confirmingForget = true}}
            }
            if !appVersionLabel.isEmpty {
                Section(MobileLocale.text("关于")) {
                    LabeledContent(MobileLocale.text("版本"), value: appVersionLabel)
                }
            }
            if !model.status.isEmpty {Section {Text(model.status).font(.footnote).foregroundStyle(.secondary)}}
        }.buttonStyle(.automatic).navigationTitle(MobileLocale.text("设置")).disabled(model.connecting)
            .alert(MobileLocale.text("忘记主机？"), isPresented: $confirmingForget) {
                Button(MobileLocale.text("取消"), role: .cancel) {}
                Button(MobileLocale.text("忘记主机"), role: .destructive, action: model.forget)
            } message: {Text(MobileLocale.text("将移除这台电脑的地址、指纹和重连凭据。"))}
            .fileImporter(isPresented: $picking, allowedContentTypes: [.json, .plainText]) {result in
                if case .success(let file) = result {model.loadInvitation(file)}
            }
    }
}

@main
struct CageMobileApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = ConnectionModel()
    @AppStorage("appearance-theme") private var themeRaw = CageTheme.system.rawValue
    @State private var showingSettings = false
    @State private var pairing = false

    private var theme: CageTheme { CageTheme.fromStorage(themeRaw) }
    private var themeBinding: Binding<CageTheme> {
        Binding(get: { theme }, set: { themeRaw = $0.rawValue })
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Group {
                    if model.showingWorkspace, let device = model.selectedDevice {
                        Workspace(webView: device.webView, theme: theme).id(device.id)
                    } else {
                        home
                    }
                }
                .navigationDestination(isPresented: $showingSettings) {
                    SettingsScreen(model: model, theme: themeBinding, connect: model.connect)
                }
            }.tint(CageStyle.ink).preferredColorScheme(theme.scheme)
                .sheet(isPresented: $pairing) {
                    ConnectionSheet(model: model, previewConnected: {
                        pairing = false; showingSettings = false; model.startPreview()
                    }).tint(CageStyle.ink).preferredColorScheme(theme.scheme)
                }
                .onChange(of: model.showingWorkspace) { _, connected in
                    if connected {pairing = false; showingSettings = false}
                }
                .onChange(of: model.relay) {model.verified = false}
                .onChange(of: model.pin) {model.verified = false}
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background {model.handleBackground()}
                    else if phase == .active {model.handleForeground()}
                }
        }
    }
    private var home: some View {
        GeometryReader { geometry in
            let brandSpacing = min(60, max(28, geometry.size.height * 0.075)) + 32
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 12)
                    VStack(spacing: brandSpacing) {
                        VStack(spacing: 12) {
                            Image("CageMark").resizable().scaledToFit().frame(width: 120, height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 16)).accessibilityHidden(true)
                            Text("SuperCage").font(.system(size: 36, weight: .semibold, design: .rounded))
                        }
                        Button {pairing = true} label: {
                            ActionLabel(title: MobileLocale.text("连接电脑"), symbol: "desktopcomputer", height: 60)
                        }
                    }.frame(maxWidth: 276).padding(.top, 32)
                    Spacer(minLength: 12)
                }.padding(.horizontal, 24).frame(maxWidth: .infinity).frame(minHeight: geometry.size.height)
            }.scrollBounceBehavior(.basedOnSize)
        }.background(CageStyle.paper.ignoresSafeArea()).buttonStyle(CageButtonStyle())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {showingSettings = true} label: {Image(systemName: "gearshape")}
                        .accessibilityLabel(MobileLocale.text("设置"))
                }
            }
    }
}
