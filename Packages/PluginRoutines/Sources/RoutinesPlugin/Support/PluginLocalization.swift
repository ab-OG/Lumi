import Foundation
import LumiLocalizationKit

/// Plugin-scoped localization service (bound to this module's resource bundle).
public let pluginLocalization = PluginLocalization(bundle: .module)

extension PluginLocalization {
    /// Singular/plural key selection for count labels.
    ///
    /// Returns the resolved format string; callers fill the `%lld`
    /// placeholder with `String(format:)`.
    public func count(_ singular: String, _ plural: String, for count: Int) -> String {
        string(count == 1 ? singular : plural)
    }
}
