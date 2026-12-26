enum RuleRegistry {
    static let allRules: [any Rule.Type] = [
        PackageIDRule.self,
        NonisolatedExtensionRule.self,
        LocalizedCopyRule.self,
        LocalizationLayerRule.self,
        AppKitLayerRule.self,
    ]
}
