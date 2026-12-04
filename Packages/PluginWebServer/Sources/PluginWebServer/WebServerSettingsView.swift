import KitWebServer
import LumiUI
import SwiftUI

/// Web Server 设置页：展示服务当前的只读运行信息。
struct WebServerSettingsView: View {
    let server: LumiWebServer

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            AppSettingsContentScaffold(maxContentWidth: nil) {
                VStack(alignment: .leading, spacing: 24) {
                    statusSection
                    connectionSection
                    discoverySection
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - 状态

    private var statusSection: some View {
        AppSettingSection(
            title: pluginLocalization.string("Status"),
            titleAlignment: .leading
        ) {
            VStack(spacing: 0) {
                AppSettingRow(
                    title: pluginLocalization.string("Run status"),
                    description: server.isRunning ? pluginLocalization.string("The service is accepting local HTTP requests.") : pluginLocalization.string("The service is not running."),
                    icon: "power"
                ) {
                    Text(server.isRunning ? pluginLocalization.string("Running") : pluginLocalization.string("Stopped"))
                        .font(.appCaption)
                        .foregroundStyle(server.isRunning ? .green : .secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(server.isRunning ? Color.green.opacity(0.15) : Color.secondary.opacity(0.15))
                        )
                }

                Divider()
                    .padding(.vertical, 8)

                AppSettingRow(
                    title: pluginLocalization.string("Registered routes"),
                    description: pluginLocalization.string("Number of HTTP routes provided by enabled plugins."),
                    icon: "link"
                ) {
                    Text("\(server.registeredRouteCount)")
                        .font(.appCaption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.secondary.opacity(0.15))
                        )
                }
            }
        }
    }

    // MARK: - 连接信息

    private var connectionSection: some View {
        AppSettingSection(
            title: pluginLocalization.string("Connection"),
            titleAlignment: .leading
        ) {
            VStack(spacing: 0) {
                AppSettingRow(
                    title: pluginLocalization.string("Listen address"),
                    description: server.listenHost == "127.0.0.1" ? pluginLocalization.string("Only accessible from this Mac.") : pluginLocalization.string("May be reachable by devices on the local network."),
                    icon: "network"
                ) {
                    Text(server.listenHost)
                        .font(.appCaption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.secondary.opacity(0.15))
                        )
                }

                Divider()
                    .padding(.vertical, 8)

                AppSettingRow(
                    title: pluginLocalization.string("Port"),
                    description: pluginLocalization.string("Configured service port; use it to access the service once it starts."),
                    icon: "number"
                ) {
                    Text("\(server.boundPort ?? server.port)")
                        .font(.appCaption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.secondary.opacity(0.15))
                        )
                }

                Divider()
                    .padding(.vertical, 8)

                AppSettingRow(
                    title: pluginLocalization.string("Authentication"),
                    description: pluginLocalization.string("Whether requests require a Bearer Token."),
                    icon: "lock.shield"
                ) {
                    Text(server.hasAuthentication ? pluginLocalization.string("Enabled") : pluginLocalization.string("Not configured"))
                        .font(.appCaption)
                        .foregroundStyle(server.hasAuthentication ? .green : .secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(server.hasAuthentication ? Color.green.opacity(0.15) : Color.secondary.opacity(0.15))
                        )
                }
            }
        }
    }

    // MARK: - 发现接口

    private var discoverySection: some View {
        AppSettingSection(
            title: pluginLocalization.string("Discovery"),
            titleAlignment: .leading
        ) {
            AppSettingRow(
                title: "GET /api/plugins",
                description: pluginLocalization.string("Lists the currently registered Web Server routes."),
                icon: "doc.plaintext"
            ) {
                Text("HTTP")
                    .font(.appCaption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.secondary.opacity(0.15))
                    )
            }
        }
    }
}

#Preview {
    WebServerSettingsView(server: LumiWebServer())
        .frame(width: 560, height: 620)
}
