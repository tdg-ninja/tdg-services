import SwiftUI

struct StatusView: View {
    @State private var services: [ServiceStatus] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("TDG Services")
                    .font(.headline)
                Spacer()
                Button {
                    ServiceStatus.syncToGroupContainer()
                    services = ServiceStatus.loadAll()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            if services.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "tray")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    Text("No services found")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("~/.tdg-services/status/")
                        .font(.caption2)
                        .foregroundColor(Color(nsColor: .tertiaryLabelColor))
                        .fontDesign(.monospaced)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                ForEach(Array(services.enumerated()), id: \.element.id) { index, service in
                    ServiceRow(service: service)
                    if index < services.count - 1 {
                        Divider().padding(.leading, 36)
                    }
                }
            }

            Divider()

            // Footer
            HStack {
                Text("Checked \(Date(), style: .relative) ago")
                    .font(.caption2)
                    .foregroundColor(Color(nsColor: .tertiaryLabelColor))
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .font(.caption)
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .frame(width: 300)
        .onAppear {
            ServiceStatus.syncToGroupContainer()
            services = ServiceStatus.loadAll()
        }
    }
}

struct ServiceRow: View {
    let service: ServiceStatus

    private var dotColor: Color {
        switch service.status {
        case "ok":      return .green
        case "error":   return .red
        case "running": return .yellow
        default:        return .gray
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)
                .padding(.top, 5)
                .padding(.leading, 14)

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(service.name)
                        .font(.system(.body, design: .monospaced))
                    Spacer()
                    if let date = service.lastRunDate {
                        Text(date, style: .relative)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                if service.status == "error", let err = service.last_error {
                    Text(err)
                        .font(.caption)
                        .foregroundColor(.red)
                        .lineLimit(2)
                }
            }
            .padding(.vertical, 10)
            .padding(.trailing, 14)
        }
    }
}
