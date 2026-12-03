// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PluginVoice",
    defaultLocalization: "en",
    platforms: [
        .macOS("14.0"),
        .iOS(.v17)
    ],
    products: [
        .library(name: "VoicePlugin", targets: ["VoicePlugin"])
    ],
    dependencies: [
        .package(path: "../../Vendor/LumiKernel"),
        .package(path: "../../Vendor/LumiProviders"),
        .package(path: "../../Vendor/LumiLocalization"),
        .package(path: "../../Vendor/LumiLogging"),
        .package(path: "../../Vendor/LumiSettings"),
        .package(path: "../ProviderChatSection"),
    ],
    targets: [
        .target(
            name: "VoicePlugin",
            dependencies: [
                .product(name: "KernelCore", package: "LumiKernel"),
                .product(name: "ProviderStorage", package: "LumiProviders"),
                .product(name: "LumiLocalizationKit", package: "LumiLocalization"),
                .product(name: "LumiLoggingKit", package: "LumiLogging"),
                .product(name: "ProviderSettingView", package: "LumiSettings"),
                .product(name: "ProviderChatSection", package: "ProviderChatSection"),
                .product(name: "ProviderConversationInput", package: "LumiProviders"),
            ],
            path: "Sources/VoicePlugin",
            resources: [.process("../../Resources/Localizable.xcstrings")]
        ),
        .testTarget(
            name: "VoicePluginTests",
            dependencies: [
                "VoicePlugin",
                .product(name: "KernelCore", package: "LumiKernel"),
            ],
            path: "Tests"
        )
    ]
)
