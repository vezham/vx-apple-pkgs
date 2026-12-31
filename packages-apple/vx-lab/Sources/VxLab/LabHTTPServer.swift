#if os(macOS) && DEBUG
import Foundation
import Network

/// A loopback listener for local fixtures and development controls. One HTTP request per connection.
@MainActor
public final class LabHTTPServer {
    public typealias Handler = @MainActor (Request) async -> LabResponse

    public struct Request {
        public let method: String
        public let path: String
        public let query: [String: String]
        public let headers: [String: String]
        public let body: Data

        public var json: [String: Any] {
            (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] ?? [:]
        }

        static let limit = 8 << 20
        enum Invalid: Error { case request }

        /// A partial header or incomplete body needs another read. Reject malformed requests outright.
        static func parse(_ data: Data) throws -> Request? {
            guard data.count <= limit else { throw Invalid.request }
            guard let boundary = data.firstRange(of: Data("\r\n\r\n".utf8)) else { return nil }
            let lines = String(decoding: data[..<boundary.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
            let start = lines[0].split(separator: " ")
            guard start.count == 3, start[1].hasPrefix("/"), !start[1].hasPrefix("//"),
                  let target = URLComponents(string: String(start[1])) else { throw Invalid.request }
            var headers: [String: String] = [:]
            for line in lines.dropFirst() {
                guard let colon = line.firstIndex(of: ":") else { throw Invalid.request }
                let key = line[..<colon].lowercased()
                guard headers[key] == nil || !["content-length", "host", "origin"].contains(key) else {
                    throw Invalid.request
                }
                headers[key] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            }
            guard headers["transfer-encoding"] == nil,
                  let length = Int(headers["content-length"] ?? "0"), (0...limit).contains(length) else {
                throw Invalid.request
            }
            let payload = data[boundary.upperBound...]
            guard payload.count >= length else { return nil }
            var query: [String: String] = [:]
            for item in target.queryItems ?? [] { query[item.name] = item.value ?? "" }
            return Request(method: String(start[0]), path: target.percentEncodedPath, query: query,
                           headers: headers, body: Data(payload.prefix(length)))
        }

        func allowsControl(port: UInt16) -> Bool {
            let hosts = ["127.0.0.1:\(port)", "localhost:\(port)"]
            guard let host = headers["host"], hosts.contains(host) else { return false }
            if let origin = headers["origin"], origin != "http://\(host)" { return false }
            return headers["sec-fetch-site"].map { $0 == "none" || $0 == "same-origin" } ?? true
        }
    }

    public let port: UInt16
    private let handler: Handler
    private var listener: NWListener?
    public private(set) var problem: String?

    public init(port: UInt16, handler: @escaping Handler) {
        self.port = port
        self.handler = handler
    }

    public func start() {
        guard listener == nil, let nwPort = NWEndpoint.Port(rawValue: port) else { return }
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: nwPort)
        parameters.allowLocalEndpointReuse = true
        do {
            let listener = try NWListener(using: parameters)
            listener.newConnectionHandler = { [weak self] connection in
                MainActor.assumeIsolated { self?.accept(connection) }
            }
            listener.stateUpdateHandler = { [weak self, port] state in
                MainActor.assumeIsolated {
                    if case .failed(let error) = state {
                        self?.problem = error.localizedDescription
                        NSLog("VxLab port \(port) failed: \(error)")
                    }
                }
            }
            listener.start(queue: .main)
            self.listener = listener
        } catch {
            problem = error.localizedDescription
        }
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    private func accept(_ connection: NWConnection) {
        connection.start(queue: .main)
        receive(on: connection, buffer: Data())
    }

    private func receive(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] data, _, isComplete, error in
            MainActor.assumeIsolated {
                guard let self else { connection.cancel(); return }
                var buffer = buffer
                if let data { buffer.append(data) }
                guard buffer.count <= Request.limit else { connection.cancel(); return }
                do {
                    if let request = try Request.parse(buffer) {
                        Task { @MainActor in
                            let response = await self.handler(request)
                            connection.send(content: response.serialized, completion: .contentProcessed { _ in connection.cancel() })
                        }
                    } else if isComplete || error != nil {
                        connection.cancel()
                    } else {
                        self.receive(on: connection, buffer: buffer)
                    }
                } catch {
                    connection.cancel()
                }
            }
        }
    }
}

public struct LabResponse {
    let status: Int
    let contentType: String
    let data: Data

    var serialized: Data {
        let reason = HTTPURLResponse.localizedString(forStatusCode: status)
        let head = "HTTP/1.1 \(status) \(reason)\r\nContent-Type: \(contentType)\r\nContent-Length: \(data.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        return Data(head.utf8) + data
    }

    public static func json(_ object: Any, status: Int = 200) -> LabResponse {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]) else {
            return LabResponse(status: 500, contentType: "application/json", data: Data(#"{"ok":false}"#.utf8))
        }
        return LabResponse(status: status, contentType: "application/json", data: data)
    }

    public static func html(_ html: String) -> LabResponse {
        LabResponse(status: 200, contentType: "text/html; charset=utf-8", data: Data(html.utf8))
    }

    public static func error(_ message: String, status: Int = 400) -> LabResponse {
        .json(["ok": false, "error": message], status: status)
    }

    public static var ok: LabResponse { .json(["ok": true]) }
}
#endif
