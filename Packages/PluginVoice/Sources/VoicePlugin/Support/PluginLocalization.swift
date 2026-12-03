import Foundation
import LumiLocalizationKit

/// Plugin-scoped localization service (bound to this module's resource bundle).
public let pluginLocalization = PluginLocalization(bundle: .module)
