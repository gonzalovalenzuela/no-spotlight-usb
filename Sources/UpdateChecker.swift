// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: Consulta en GitHub la última versión publicada. No descarga nada.
// EN: Asks GitHub for the latest published version. Does not download anything.
enum UpdateChecker {
    static let pageURL = URL(string: "https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest")!
    private static let apiURL = URL(string: "https://api.github.com/repos/gonzalovalenzuela/no-spotlight-usb/releases/latest")!
    private static let lastCheckKey = "lastUpdateCheck"
    private static let latestKey = "latestVersion"
    private static let day: TimeInterval = 24 * 60 * 60

    private struct Release: Decodable {
        let tag_name: String
    }

    // ES: Versión más nueva que esta, según la última consulta.
    // EN: Version newer than this one, according to the last check.
    static var available: String? {
        guard Settings.isOn(Settings.updatesKey),
              let latest = UserDefaults.standard.string(forKey: latestKey),
              let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              latest.compare(current, options: .numeric) == .orderedDescending
        else { return nil }
        return latest
    }

    static func checkIfDue() async {
        let defaults = UserDefaults.standard
        let last = defaults.object(forKey: lastCheckKey) as? Date ?? .distantPast
        guard Settings.isOn(Settings.updatesKey), abs(last.timeIntervalSinceNow) >= day else { return }

        // ES: Si falla, por ejemplo sin conexión, se reintenta más tarde.
        // EN: If it fails, for example with no connection, it retries later.
        var request = URLRequest(url: apiURL)
        request.setValue("NoSpotlightUSB", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession(configuration: .ephemeral).data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let release = try? JSONDecoder().decode(Release.self, from: data)
        else { return }
        defaults.set(String(release.tag_name.drop { $0 == "v" }), forKey: latestKey)
        defaults.set(Date(), forKey: lastCheckKey)
    }
}
