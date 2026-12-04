import LumiUI
import SwiftUI

// MARK: - About View

/// 剪贴板管理插件关于视图 —— 以产品落地页的形式介绍功能。
struct ClipboardManagerAboutView: View {
    @LumiTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            hero
            featuresSection
            howItWorksSection
            tipsSection
        }
    }

    // MARK: - Hero

    private var hero: some View {
        LandingHero(
            icon: "square.on.square",
            accent: theme.info,
            tagline: L("Record every copy automatically — revisit, search, and reuse it anytime, so your clipboard history is never lost."),
            chips: [L("History"), L("Snippets"), L("Full-Text Search")],
            metrics: [
                .init(value: "4", label: L("Core Features")),
                .init(value: "3", label: L("Content Types")),
                .init(value: "∞", label: L("Traceable"))
            ]
        )
        .landingAppear(delay: 0)
    }

    // MARK: - 核心功能

    private var featuresSection: some View {
        LandingSection(title: L("Core Features"), icon: "square.grid.2x2", subtitle: L("Turn your clipboard into searchable personal knowledge")) {
            LandingFeatureGrid(items: [
                .init(icon: "square.on.square", tint: theme.primary,
                      title: L("Clipboard History"),
                      description: L("Tracks clipboard changes so you can access anything you copied before.")),
                .init(icon: "scissors", tint: theme.warning,
                      title: L("Snippet Management"),
                      description: L("Save frequently used snippets and insert them with one click — no more retyping.")),
                .init(icon: "magnifyingglass", tint: theme.info,
                      title: L("Quick Search"),
                      description: L("Full-text search across history to find what you need instantly.")),
                .init(icon: "trash", tint: theme.error,
                      title: L("Auto-Cleanup"),
                      description: L("Automatically recycles expired entries by policy to keep storage in check."))
            ])
        }
        .landingAppear(delay: 0.05)
    }

    // MARK: - 工作原理

    private var howItWorksSection: some View {
        LandingSection(title: L("How It Works"), icon: "gearshape.2", subtitle: L("Stored locally, ready when you need it")) {
            LandingStepFlow(steps: [
                .init(title: L("Automatic Monitoring"), description: L("Quietly monitors clipboard changes in the background."), icon: "antenna.radiowaves.left.and.right"),
                .init(title: L("Local Storage"), description: L("History is safely stored in a local database — nothing is uploaded to any server.")),
                .init(title: L("Search & Filter"), description: L("Search and filter to find the right entry fast.")),
                .init(title: L("Multi-Type Support"), description: L("Works with text, images, and rich text."))
            ])
        }
        .landingAppear(delay: 0.1)
    }

    // MARK: - 使用技巧

    private var tipsSection: some View {
        LandingSection(title: L("Tips"), icon: "lightbulb") {
            AppCard(style: .subtle, cornerRadius: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    tipRow(L("Use a keyboard shortcut to bring up the clipboard panel quickly."))
                    tipRow(L("Pin frequently used items to keep them at hand."))
                    tipRow(L("Adjust the auto-cleanup policy to balance history and storage."))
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
        pluginLocalization.string(key)
    }
}

#Preview {
    ScrollView {
        ClipboardManagerAboutView()
            .padding(22)
    }
    .frame(width: 560, height: 900)
}
