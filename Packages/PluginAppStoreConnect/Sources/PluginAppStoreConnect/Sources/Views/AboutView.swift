import LumiUI
import SwiftUI

// MARK: - About View

/// App Store Connect 插件关于视图 —— 以产品落地页的形式介绍功能。
struct AboutView: View {
    @LumiTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            hero
            featuresSection
            workflowSection
            tipsSection
        }
    }

    // MARK: - Hero

    private var hero: some View {
        LandingHero(
            icon: "shippingbox",
            accent: theme.primary,
            tagline: L("Manage App Store Connect right in the app: apps, metadata, screenshots, and versions — submit for release in one place."),
            chips: [L("Metadata"), L("Screenshots"), L("Version Management")],
            metrics: [
                .init(value: "4", label: L("Core Capabilities")),
                .init(value: "1", label: L("API Key")),
                .init(value: "0", label: L("Without Leaving the App"))
            ]
        )
        .landingAppear(delay: 0)
    }

    // MARK: - 核心能力

    private var featuresSection: some View {
        LandingSection(title: L("Core Capabilities"), icon: "square.grid.2x2", subtitle: L("Covers every step of the release routine")) {
            LandingFeatureGrid(items: [
                .init(icon: "app.dashed", tint: theme.primary,
                      title: L("App Management"),
                      description: L("Manage your App Store Connect apps, metadata, and screenshots in one place.")),
                .init(icon: "photo.on.rectangle", tint: theme.info,
                      title: L("Screenshot Management"),
                      description: L("Upload, preview, and organize app screenshots for every device.")),
                .init(icon: "text.alignleft", tint: theme.warning,
                      title: L("Metadata Editing"),
                      description: L("Edit localized copy such as app info, description, and keywords.")),
                .init(icon: "clock.arrow.circlepath", tint: theme.success,
                      title: L("Version Management"),
                      description: L("Create and manage app versions for submission."))
            ])
        }
        .landingAppear(delay: 0.05)
    }

    // MARK: - 工作流

    private var workflowSection: some View {
        LandingSection(title: L("Workflows"), icon: "arrow.triangle.branch.and.merge", subtitle: L("Four steps from connection to submission")) {
            LandingStepFlow(steps: [
                .init(title: L("Connect the API"), description: L("Configure your App Store Connect API key in the plugin settings."), icon: "key.fill"),
                .init(title: L("Fetch Apps"), description: L("Fetch app info and existing metadata.")),
                .init(title: L("Edit & Upload"), description: L("Update copy, upload screenshots, and preview changes live.")),
                .init(title: L("Submit Changes"), description: L("Submit your changes directly to App Store Connect."))
            ])
        }
        .landingAppear(delay: 0.1)
    }

    // MARK: - 使用提示

    private var tipsSection: some View {
        LandingSection(title: L("Tips"), icon: "lightbulb") {
            AppCard(style: .subtle, cornerRadius: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    tipRow(L("Configure your API key in the plugin settings first."))
                    tipRow(L("Pick the app you want to manage from the toolbar."))
                    tipRow(L("All changes are submitted directly to App Store Connect."))
                }
            }
        }
        .landingAppear(delay: 0.15)
    }

    private func tipRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 13))
                .foregroundStyle(theme.warning)
            Text(text)
                .font(.appCaption)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Localization

    private func L(_ key: String) -> String {
        AppStoreConnectLocalization.string(key, bundle: .module)
    }
}

#Preview {
    ScrollView {
        AboutView()
            .padding(22)
    }
    .frame(width: 560, height: 900)
}
