import Foundation

/// 把发往 Apple 认证域名的请求，在 URLSession 层全部改道到我们自己的反代。
///
/// 背景：国内直连 gsa.apple.com 不通，anisette 的 provisioning 里
/// 「用 cpim 换 ptm/tk」那一步会 401（PPPTM-TKENDPOINT RETURNED HTTP 401）。
/// AnisetteKit 只暴露了 lookupURL 一个可配端点，其余请求写死直连 Apple，
/// 所以在 URLProtocol 这一层统一劫持。
final class AppleProxyURLProtocol: URLProtocol {

    /// 需要劫持的 Apple 域名
    private static let javaHosts: Set<String> = [
        "gsa.apple.com",
        "gsa.apple.com.cn",
        "idmsa.apple.com",
        "idmsa.apple.com.cn",
        "appleid.apple.com"
    ]

    /// 我们的反代入口（与 App 内 anisetteURL 保持一致）
    static let proxyHost = "ani.oooai.org"

    private var innerTask: URLSessionDataTask?
    private var innerSession: URLSession?

    // MARK: - URLProtocol

    override class func canInit(with request: URLRequest) -> Bool {
        guard let host = request.url?.host?.lowercased() else { return false }
        return javaHosts.contains(host)
    }

    override class func canInit(with task: URLSessionTask) -> Bool {
        let req = task.currentRequest ?? task.originalRequest
        guard let r = req else { return false }
        return canInit(with: r)
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url,
              let host = url.host?.lowercased(),
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        // 组装反向代理路径：/gsa/** 或 /idmsa/**
        let prefix: String
        if host.contains("idmsa") || host.contains("appleid") {
            prefix = "/idmsa"
        } else {
            prefix = "/gsa"
        }

        components.scheme = "https"
        components.host = Self.proxyHost
        components.port = nil
        components.path = prefix + components.path

        guard let newURL = components.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        var newRequest = URLRequest(url: newURL)
        newRequest.httpMethod = request.httpMethod
        newRequest.timeoutInterval = max(request.timeoutInterval, 30)

        // 透传原始头，但去掉会影响反代路由的
        var headers = request.allHTTPHeaderFields ?? [:]
        headers.removeValue(forKey: "Host")
        headers.removeValue(forKey: "Content-Length")
        newRequest.allHTTPHeaderFields = headers

        // body 可能是 stream，必须读出来
        newRequest.httpBody = Self.extractBody(from: request)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = []   // 关键：避免递归劫持
        config.timeoutIntervalForRequest = max(request.timeoutInterval, 30)
        config.timeoutIntervalForResource = 120

        let session = URLSession(configuration: config)
        self.innerSession = session

        let task = session.dataTask(with: newRequest) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                self.client?.urlProtocol(self, didFailWithError: error)
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                self.client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }

            // Apple 若返回 3xx，直接把 Location 交回去，由系统处理
            if (300...399).contains(httpResponse.statusCode),
               let location = httpResponse.value(forHTTPHeaderField: "Location"),
               let locationURL = URL(string: location) {
                var redirectRequest = URLRequest(url: locationURL)
                redirectRequest.httpMethod = self.request.httpMethod
                self.client?.urlProtocol(self, wasRedirectedTo: redirectRequest, redirectResponse: httpResponse)
                self.client?.urlProtocolDidFinishLoading(self)
                return
            }

            self.client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
            if let data = data, !data.isEmpty {
                self.client?.urlProtocol(self, didLoad: data)
            }
            self.client?.urlProtocolDidFinishLoading(self)
        }

        self.innerTask = task
        task.resume()
    }

    override func stopLoading() {
        innerTask?.cancel()
        innerTask = nil
        innerSession?.invalidateAndCancel()
        innerSession = nil
    }

    // MARK: - Body

    private static func extractBody(from request: URLRequest) -> Data? {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return nil }

        stream.open()
        defer { stream.close() }

        var data = Data()
        let bufferSize = 16 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: bufferSize)
            if read <= 0 { break }
            data.append(buffer, count: read)
        }
        return data.isEmpty ? nil : data
    }

    // MARK: - Install

    /// 在 App 启动时调用一次
    static func install() {
        URLProtocol.registerClass(AppleProxyURLProtocol.self)
    }
}
