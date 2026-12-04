import LumiUI
import SwiftUI

/// 网络管理插件关于视图 —— 以「实时仪表盘」为主轴的落地页。
struct NetworkManagerAboutView: View {
    @LumiTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            hero
            statsSection
            capabilitiesSection
            howItWorksSection
        }
    }

    // MARK: - Hero

    private var hero: some View {
        LandingHero(
            icon: "wifi",
            accent: theme.success,
            tagline: L("Monitor upload/download speed, traffic statistics, and process usage in real time; view network status from the menu bar."),
            chips: [L("Live Speed Test"), L("Traffic Statistics"), L("Process Monitor"), L("Menu Bar")],
            metrics: [
                .init(value: "↑↓", label: L("Real-Time Rate")),
                .init(value: L("Chart"), label: L("Traffic History")),
                .init(value: L("Processes"), label: L("Per-App Usage"))
            ]
        )
        .landingAppear()
    }

    // MARK: - 实时状态

    private var statsSection: some View {
        LandingSection(title: L("Network Status at a Glance"), icon: "chart.bar.fill") {
            LandingStatStrip(accent: theme.success, metrics: [
                .init(value: "↑↓", label: L("Upload / Download")),
                .init(value: "GB", label: L("Total Traffic")),
                .init(value: "Top", label: L("Top Consumers")),
                .init(value: L("Menu Bar"), label: L("Always Visible"))
            ])
        }
        .landingAppear(delay: 0.05)
    }

    // MARK: - 核心能力

    private var capabilitiesSection: some View {
        LandingSection(title: L("Core Capabilities"), icon: "square.grid.2x2") {
            LandingFeatureGrid(items: [
                .init(icon: "speedometer", tint: theme.success,
                      title: L("Live Speed Test"),
                      description: L("Track upload and download speeds in real time with detailed statistics.")),
                .init(icon: "chart.xyaxis.line", tint: theme.info,
                      title: L("Traffic Statistics"),
                      description: L("Cumulative data usage over time, shown in historical charts.")),
                .init(icon: "app.dashed", tint: theme.warning,
                      title: L("Process Monitor"),
                      description: L("See which apps are using network bandwidth.")),
                .init(icon: "menubar.rectangle", tint: theme.primary,
                      title: L("Menu Bar Integration"),
                      description: L("Check network status quickly from the menu bar."))
            ])
        }
        .landingAppear(delay: 0.1)
    }

    // MARK: - 工作原理

    private var howItWorksSection: some View {
        LandingSection(title: L("How It Works"), icon: "gearshape.2") {
            LandingStepFlow(steps: [
                .init(title: L("Collect Data"), description: L("Reads upload and download traffic from network interfaces."), icon: "antenna.radiowaves.left.and.right"),
                .init(title: L("Attribute by Process"), description: L("Attributes bandwidth usage to the corresponding app.")),
                .init(title: L("Draw Charts"), description: L("Generates live graphs and historical statistics.")),
                .init(title: L("Menu Bar Display"), description: L("Lives in the menu bar for a glance anytime."))
            ])
        }
        .landingAppear(delay: 0.15)
    }

    // MARK: - Localization

    private func L(_ key: String) -> String {
        pluginLocalization.string(key)
    }
}

#Preview {
    ScrollView {
        NetworkManagerAboutView()
            .padding(22)
    }
    .frame(width: 560, height: 900)
}
