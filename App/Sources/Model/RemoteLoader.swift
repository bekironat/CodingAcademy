import Foundation
import MarkdownCore

/// Downloads Markdown documents that lessons link to, such as Swift Evolution proposals and
/// chapters of The Swift Programming Language. Adapted from the Markdown Viewer's loader.
///
/// Uses the shared URL cache, so a reference read once stays readable offline, and falls back to
/// the offline pack (`OfflinePack`) when the network fails.
enum RemoteLoader {
    static let maxBytes = 10 * 1024 * 1024

    struct LoadError: LocalizedError {
        let errorDescription: String?
        var statusCode: Int?
    }

    static func text(at url: URL, reload: Bool = false, useOfflineCopy: Bool = true) async throws -> String {
        do {
            return try await download(url, reload: reload)
        } catch let error as URLError where useOfflineCopy {
            if let saved = OfflinePack.savedText(for: url) { return saved }
            throw error
        }
    }

    private static func download(_ url: URL, reload: Bool) async throws -> String {
        var request = URLRequest(url: url,
                                 cachePolicy: reload ? .reloadIgnoringLocalCacheData : .useProtocolCachePolicy,
                                 timeoutInterval: 20)
        request.setValue("text/markdown, text/plain;q=0.9, */*;q=0.5", forHTTPHeaderField: "Accept")
        let data: Data
        let response: URLResponse
        do {
            // Stops reading once the body passes the limit instead of buffering all of it.
            (data, response) = try await LimitedDownload.data(for: request, maxBytes: maxBytes)
        } catch is LimitedDownload.TooLarge {
            throw LoadError(errorDescription: "This document is larger than 10 MB.")
        } catch let error as URLError where !reload && [.notConnectedToInternet, .networkConnectionLost, .timedOut,
                                                         .cannotFindHost, .cannotConnectToHost, .dataNotAllowed].contains(error.code) {
            // Offline: fall back to a cached copy if there is one.
            request.cachePolicy = .returnCacheDataDontLoad
            guard let cached = try? await URLSession.shared.data(for: request) else { throw error }
            (data, response) = cached
        }
        if let http = response as? HTTPURLResponse {
            switch http.statusCode {
            case 200..<300: break
            case 404: throw LoadError(errorDescription: "The server couldn't find this document (404).", statusCode: 404)
            case 401, 403: throw LoadError(errorDescription: "This document isn't public (\(http.statusCode)).")
            default: throw LoadError(errorDescription: "The server returned an error (\(http.statusCode)).")
            }
            if let type = http.mimeType?.lowercased(), type == "text/html" || type == "application/xhtml+xml" {
                throw LoadError(errorDescription: "This link opens a web page, not a Markdown file.")
            }
        }
        guard data.count <= maxBytes else { throw LoadError(errorDescription: "This document is larger than 10 MB.") }
        return String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    }
}
