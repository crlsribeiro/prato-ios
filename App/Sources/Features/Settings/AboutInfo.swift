import Foundation

/// The version of this build, as the bundle says it. Never written by hand in a text.
struct AppVersion: Equatable {
    let number: String
    let build: String

    init(info: [String: Any] = Bundle.main.infoDictionary ?? [:]) {
        number = info["CFBundleShortVersionString"] as? String ?? ""
        build = info["CFBundleVersion"] as? String ?? ""
    }
}

/// The privacy policy and the contact, set in `Config/Base.xcconfig`. What is not set yet is `nil`, and its row does
/// not show: a link never leads nowhere.
struct AboutLinks: Equatable {
    let privacyPolicy: URL?
    let contact: URL?

    init(info: [String: Any] = Bundle.main.infoDictionary ?? [:]) {
        privacyPolicy = Self.text("PrivacyPolicyPage", in: info).flatMap { page in
            URL(string: "https://\(page)").flatMap { $0.host()?.contains(".") == true ? $0 : nil }
        }
        contact = Self.text("SupportEmail", in: info).flatMap { email in
            email.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]+/) == nil ? nil : URL(string: "mailto:\(email)")
        }
    }

    private static func text(_ entry: String, in info: [String: Any]) -> String? {
        let text = (info[entry] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        return text.isEmpty ? nil : text
    }
}

/// Where the numbers of the foods come from. The citations are the same in every language.
enum FoodSourceCitation: String, CaseIterable, Identifiable {
    case usda
    case taco

    var id: Self { self }

    /// The list without photo analysis only has foods of the TACO table.
    static func used(sendsPhotos: Bool) -> [Self] {
        sendsPhotos ? allCases : [.taco]
    }

    var citation: String {
        switch self {
        case .usda:
            "U.S. Department of Agriculture, Agricultural Research Service. FoodData Central: "
                + "Food and Nutrient Database for Dietary Studies (FNDDS) 2021-2023."
        case .taco:
            "Núcleo de Estudos e Pesquisas em Alimentação (NEPA), Universidade Estadual de Campinas (UNICAMP). "
                + "Tabela Brasileira de Composição de Alimentos – TACO. 4. ed. rev. e ampl. "
                + "Campinas: NEPA-UNICAMP, 2011. 161 p."
        }
    }

    var termsKey: String { "about.source.\(rawValue).terms" }

    var page: URL? {
        switch self {
        case .usda: URL(string: "https://fdc.nal.usda.gov")
        case .taco: URL(string: "https://www.nepa.unicamp.br")
        }
    }
}
