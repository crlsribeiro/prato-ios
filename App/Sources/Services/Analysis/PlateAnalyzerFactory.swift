import Core

/// Chooses who analyzes the photos of this build.
enum PlateAnalyzerFactory {
    /// The real service when the build has the address of a server and App Attest exists. Otherwise example answers
    /// in Dev (see `isExample`), and nobody in QA and Prod. `nil` with the `photoAnalysis` flag off.
    static func make(
        enabled: Bool,
        environment: AppEnvironment,
        table: FoodTable,
        language: FoodLanguage,
        server: PlateServer? = .configured(),
        attest: any AppAttesting = SystemAppAttest(),
        store: any DeviceKeyStoring = KeychainDeviceKeyStore()
    ) -> (any PlateAnalyzing)? {
        guard enabled else { return nil }
        if let server, attest.isSupported {
            return RemotePlateAnalyzer(server: server, attest: attest, store: store, table: table, language: language)
        }
        #if DEBUG
            return environment == .dev ? FakePlateAnalyzer(table: table, language: language) : nil
        #else
            return nil
        #endif
    }
}
