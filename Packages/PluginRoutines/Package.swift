// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PluginRoutines",
    defaultLocalization: "en",
    platforms: [
        .macOS("14.0"),
        .iOS(.v17)
    ],
    products: [
        .library(name: "RoutinesPlugin", targets: ["RoutinesPlugin"])
    ],
    dependencies: [
        .package(path: "../../Vendor/LumiKernel"),
        .package(path: "../../Vendor/LumiProviders"),
        .package(path: "../../Vendor/LumiLocalization"),
        .package(path: "../../Vendor/LumiLogging"),
        .package(path: "../../Vendor/LumiSettings"),
        .package(path: "../ProviderConversation"),
        .package(path: "../ProviderMessageSender"),
    ],
    targets: [
        .target(
            name: "RoutinesPlugin",
            dependencies: [
                .product(name: "KernelCore", package: "LumiKernel"),
                .product(name: "ProviderStorage", package: "LumiProviders"),
                .product(name: "LumiLocalizationKit", package: "LumiLocalization"),
                .product(name: "LumiLoggingKit", package: "LumiLogging"),
                .product(name: "ProviderSettingView", package: "LumiSettings"),
                .product(name: "ProviderConversation", package: "ProviderConversation"),
                .product(name: "ProviderMessageSender", package: "ProviderMessageSender"),
            ],
            path: "Sources/RoutinesPlugin",
            resources: [.process("../../Resources/Localizable.xcstrings")]
        ),
        .testTarget(
            name: "RoutinesPluginTests",
            dependencies: [
                "RoutinesPlugin",
                .product(name: "KernelCore", package: "LumiKernel"),
                .product(name: "ProviderConversation", package: "ProviderConversation"),
                .product(name: "ProviderMessageSender", package: "ProviderMessageSender"),
            ],
            path: "Tests"
        )
    ]
)
