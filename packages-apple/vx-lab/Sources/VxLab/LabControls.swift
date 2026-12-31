#if os(macOS) && DEBUG
import AppKit

public extension LabHTTPServer {
    /// Use this factory for controls. Mock websites use separate listeners without input routes.
    static func control(port: UInt16, appName: String, routes: [String] = [],
                        handle: @escaping Handler = { _ in .error("No route", status: 404) }) -> LabHTTPServer {
        LabInput.watchMenus()
        return LabHTTPServer(port: port) { request in
            guard request.allowsControl(port: port) else { return .error("Forbidden", status: 403) }
            // Driving the app must never take the screen from whatever you are using. If a click or
            // a focused field makes the lab active, hand activation straight back.
            let before = NSWorkspace.shared.frontmostApplication
            let wasActive = NSApp.isActive
            let response: LabResponse
            if let standard = await LabInput.route(request, appName: appName, routes: routes) {
                response = standard
            } else {
                response = await handle(request)
            }
            let wantsFront = request.path == "/do" && request.json["action"] as? String == "front"
            if !wasActive, !wantsFront {
                try? await Task.sleep(for: .milliseconds(120))
                if NSApp.isActive, let before, before.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                    before.activate()
                }
            }
            return response
        }
    }
}

extension LabInput {
    public static func windowInfo() -> [String: Any]? {
        guard let window = Self.window else { return nil }
        let primary = NSScreen.screens.first?.frame.height ?? 0
        let f = window.frame
        return ["id": window.windowNumber, "isKey": window.isKeyWindow,
                "points": [Int(f.width), Int(f.height)],
                "scale": window.backingScaleFactor,
                // For `screencapture -R`: global, top-left origin.
                "screenRect": [Int(f.minX), Int(primary - f.maxY), Int(f.width), Int(f.height)]]
    }

    private static let standardRoutes = [
        "GET /window", "GET /tree?depth=", "GET /find?text=&role=",
        "POST /click {x,y,count?,right?,mods?}", "POST /press {text,role?,index?}", "POST /hover {x,y}",
        "POST /drag {from,to,steps?}", "POST /scroll {x,y,dy,dx?}", "POST /type {text}", "POST /key {key,mods?}",
    ]

    static func route(_ r: LabHTTPServer.Request, appName: String, routes: [String]) async -> LabResponse? {
        let j = r.json
        func num(_ k: String) -> Double? { (j[k] as? NSNumber)?.doubleValue ?? r.query[k].flatMap(Double.init) }
        func str(_ k: String) -> String? { j[k] as? String ?? r.query[k] }
        let mods = flags(j["mods"] as? [String] ?? (str("mods")?.split(separator: ",").map(String.init) ?? []))

        switch (r.method, r.path) {
        case ("GET", "/"), ("GET", "/health"):
            return .json(["ok": true, "app": appName, "routes": standardRoutes + routes])
        case ("GET", "/window"):
            return .json(windowInfo() ?? ["error": "No window"])
        case ("GET", "/tree"):
            debugAttributes = r.query["debug"] == "1"
            return .json(tree(maxDepth: Int(min(60, max(0, num("depth") ?? 40)))))
        case ("GET", "/find"), ("POST", "/find"):
            let found = find(str("text") ?? "", role: str("role"))
            return .json(found.prefix(30).map { f in
                ["label": label(f.element) ?? "",
                 "role": role(f.element) ?? "",
                 "frame": [Int(f.frame.minX), Int(f.frame.minY), Int(f.frame.width), Int(f.frame.height)]] as [String: Any]
            })
        case ("POST", "/click"):
            guard let x = num("x"), let y = num("y") else { return .error("Give x and y in window points") }
            await click(x: x, y: y, count: Int(min(3, max(1, num("count") ?? 1))), right: j["right"] as? Bool ?? false, flags: mods)
            return .ok
        case ("POST", "/press"):
            guard let text = str("text") else { return .error("Give text: a label, title or identifier") }
            let found = find(text, role: str("role"))
            let index = Int(exactly: num("index") ?? 0) ?? -1
            guard found.indices.contains(index) else { return .error("Nothing matches \"\(text)\" (\(found.count) found)", status: 404) }
            let how = await press(found[index])
            let f = found[index].frame
            return .json(["ok": true, "how": how, "matches": found.count, "frame": [Int(f.minX), Int(f.minY), Int(f.width), Int(f.height)]])
        case ("POST", "/hover"):
            guard let x = num("x"), let y = num("y") else { return .error("Give x and y") }
            hover(x: x, y: y)
            return .ok
        case ("POST", "/drag"):
            guard let from = j["from"] as? [Double], let to = j["to"] as? [Double], from.count == 2, to.count == 2 else {
                return .error("Give from: [x, y] and to: [x, y]")
            }
            await drag(from: (from[0], from[1]), to: (to[0], to[1]), steps: Int(min(600, max(2, num("steps") ?? 12))), flags: mods)
            return .ok
        case ("POST", "/scroll"):
            guard let x = num("x"), let y = num("y") else { return .error("Give x and y") }
            scroll(x: x, y: y, dx: num("dx") ?? 0, dy: num("dy") ?? 0)
            return .ok
        case ("POST", "/type"):
            guard let text = str("text") else { return .error("Give text") }
            await type(text)
            return .ok
        case ("POST", "/key"):
            guard let key = str("key") else { return .error("Give key, like \"k\", \"return\", \"escape\", \"left\"") }
            Self.key(key, flags: mods)
            return .ok
        default:
            return nil
        }
    }
}
#endif
