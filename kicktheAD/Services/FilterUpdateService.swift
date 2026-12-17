//
//  FilterUpdateService.swift
//  kicktheAD
//
//  Fetches and parses public EasyList / host-style filter lists asynchronously
//  for background and manual filter updates.
//

import Foundation

enum FilterUpdateService {

    private static let coreSources: [(key: String, url: String, maxDomains: Int)] = [
        ("ads", "https://pgl.yoyo.org/adservers/serverlist.php?hostformat=adblockplus&showintro=0&mimetype=plaintext", 1500),
        ("tracking", "https://easylist.to/easylist/easyprivacy.txt", 1100),
        ("malware", "https://malware-filter.gitlab.io/malware-filter/urlhaus-filter-online.txt", 700)
    ]

    /// Downloads enabled core and regional filter lists and returns an updated cache.
    static func fetchUpdates(enabledLanguageIDs: Set<String>) async -> RemoteFilterCache {
        var domainsByKey: [String: [String]] = [:]
        var errors: [String] = []

        var sources: [(key: String, url: String, maxDomains: Int)] = coreSources
        for language in RegionalLanguage.all where language.isAlwaysIncluded || enabledLanguageIDs.contains(language.id) {
            if let remoteURL = language.remoteListURL {
                let limit = language.isAlwaysIncluded ? 1000 : 400
                sources.append(("lang_\(language.id)", remoteURL, limit))
            }
        }

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 15
        sessionConfig.timeoutIntervalForResource = 30
        let session = URLSession(configuration: sessionConfig)

        await withTaskGroup(of: (String, [String], String?).self) { group in
            for source in sources {
                group.addTask {
                    guard let url = URL(string: source.url) else {
                        return (source.key, [], "Invalid URL for \(source.key)")
                    }
                    do {
                        let (data, response) = try await session.data(from: url)
                        guard let httpResponse = response as? HTTPURLResponse,
                              (200...299).contains(httpResponse.statusCode),
                              let text = String(data: data, encoding: .utf8) else {
                            return (source.key, [], "Unavailable: \(source.key)")
                        }
                        let domains = parseDomains(from: text, limit: source.maxDomains)
                        return (source.key, domains, nil)
                    } catch {
                        return (source.key, [], "\(source.key): \(error.localizedDescription)")
                    }
                }
            }

            for await (key, domains, error) in group {
                if !domains.isEmpty {
                    domainsByKey[key] = domains
                }
                if let error {
                    errors.append(error)
                }
            }
        }

        return RemoteFilterCache(
            domainsByKey: domainsByKey,
            selectorsByKey: [:],
            lastUpdated: Date(),
            lastError: errors.isEmpty ? nil : errors.joined(separator: "; ")
        )
    }

    /// Parses standard AdBlock Plus domain rules (`||example.com^`) into clean domain strings.
    nonisolated private static func parseDomains(from content: String, limit: Int) -> [String] {
        var seen = Set<String>()
        var results: [String] = []
        results.reserveCapacity(min(limit, 1024))

        for rawLine in content.split(whereSeparator: \.isNewline) {
            if results.count >= limit { break }
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard line.hasPrefix("||"), !line.hasPrefix("||*") else { continue }
            guard !line.contains("$") || line.contains("third-party") || line.contains("3p") else { continue }

            let afterPrefix = line.dropFirst(2)
            let hostPart: Substring
            if let caret = afterPrefix.firstIndex(of: "^") {
                hostPart = afterPrefix[..<caret]
            } else if let dollar = afterPrefix.firstIndex(of: "$") {
                hostPart = afterPrefix[..<dollar]
            } else {
                continue
            }

            let candidate = String(hostPart).lowercased()
            let allowedChars = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-")
            guard !candidate.contains("/"),
                  !candidate.contains("*"),
                  !candidate.contains(" "),
                  !candidate.contains(".."),
                  !candidate.hasPrefix("."),
                  !candidate.hasSuffix("."),
                  !candidate.hasPrefix("-"),
                  !candidate.hasSuffix("-"),
                  candidate.unicodeScalars.allSatisfy({ allowedChars.contains($0) }),
                  candidate.contains("."),
                  candidate.count >= 4,
                  candidate.count <= 120 else {
                continue
            }

            if seen.insert(candidate).inserted {
                results.append(candidate)
            }
        }

        return results
    }
}
