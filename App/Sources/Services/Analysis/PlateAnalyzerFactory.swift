import Core

/// Chooses who analyzes the photos of this build.
enum PlateAnalyzerFactory {
    /// `nil` with the `photoAnalysis` flag off, and in QA and Prod until the network client exists (PR 4).
    static func make(
        enabled: Bool,
        environment: AppEnvironment,
        table: FoodTable,
        language: FoodLanguage
    ) -> (any PlateAnalyzing)? {
        guard enabled, environment == .dev else { return nil }
        #if DEBUG
            return FakePlateAnalyzer(table: table, language: language)
        #else
            return nil
        #endif
    }
}
