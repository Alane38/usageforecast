import Foundation

/// Lecture des dates ISO 8601 de la réponse d'usage de claude.ai. Claude a retiré les fractions de seconde de `resets_at`
/// (constaté le 17/12/2026 : « 2026-12-17T17:00:00+00:00 », contre « …:00.123456+00:00 » avant) ; les deux formes sont lues.
enum ResetDate {
    static func parse(_ text: String) -> Date? {
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFraction.date(from: text) { return date }
        return ISO8601DateFormatter().date(from: text)
    }
}
