import Foundation

/// Une organisation claude.ai (compte personnel, équipe) dont on peut suivre l'usage.
struct Organization: Identifiable, Equatable {
    let id: String
    let name: String
    /// Seules les organisations avec la capacité « chat » ont des limites d'usage à suivre.
    let hasChat: Bool
}

enum OrganizationList {
    /// Lit la réponse de `claude.ai/api/organizations` : un tableau d'objets `uuid`, `name`, `capabilities`.
    /// Tolérant : une entrée sans identifiant est ignorée, un nom absent devient « Organisation » suivi du début de l'identifiant.
    static func parse(_ data: Data) -> [Organization] {
        guard let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return [] }
        return list.compactMap { entry in
            guard let id = entry["uuid"] as? String, !id.isEmpty else { return nil }
            let name = (entry["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "Organisation \(id.prefix(8))"
            let capabilities = entry["capabilities"] as? [String] ?? []
            return Organization(id: id, name: name, hasChat: capabilities.contains("chat"))
        }
    }

    /// Organisations proposées dans les réglages : celles qui ont des limites d'usage, sinon toutes (réponse sans capacités).
    static func followable(_ organizations: [Organization]) -> [Organization] {
        let withChat = organizations.filter(\.hasChat)
        return withChat.isEmpty ? organizations : withChat
    }

    /// Organisation active lue dans la réponse de `claude.ai/api/bootstrap`. Claude a retiré `account.lastActiveOrgId` : l'identifiant
    /// est désormais dans `account.memberships[].organization.uuid`. On prend d'abord l'ancien champ (au cas où il reviendrait),
    /// sinon la première organisation avec la capacité « chat » (celle qui a des limites d'usage), sinon la première.
    static func fromBootstrap(_ data: Data) -> String? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let account = root["account"] as? [String: Any] else { return nil }
        if let legacy = account["lastActiveOrgId"] as? String, !legacy.isEmpty { return legacy }
        let memberships = (account["memberships"] as? [[String: Any]]) ?? []
        let entries = memberships.compactMap { $0["organization"] as? [String: Any] }
        let found = entries.compactMap { entry -> Organization? in
            guard let id = entry["uuid"] as? String, !id.isEmpty else { return nil }
            let capabilities = entry["capabilities"] as? [String] ?? []
            return Organization(id: id, name: "", hasChat: capabilities.contains("chat"))
        }
        return (found.first(where: \.hasChat) ?? found.first)?.id
    }

    /// Organisation à interroger : le choix de l'utilisateur s'il existe encore, sinon la dernière active du cookie.
    static func resolve(selected: String?, available: [Organization], cookieOrg: String?) -> String? {
        if let selected, available.isEmpty || available.contains(where: { $0.id == selected }) { return selected }
        return cookieOrg
    }
}
