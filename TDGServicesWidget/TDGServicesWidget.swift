import WidgetKit
import SwiftUI

// MARK: - Timeline

struct ServiceEntry: TimelineEntry {
    let date: Date
    let services: [ServiceStatus]

    var hasError: Bool { services.contains { $0.status == "error" } }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ServiceEntry {
        ServiceEntry(date: Date(), services: [
            ServiceStatus(
                name: "note-extractor",
                status: "ok",
                last_run: ISO8601DateFormatter().string(from: Date()),
                last_error: nil,
                run_count: 1,
                updated_at: nil
            )
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (ServiceEntry) -> Void) {
        completion(ServiceEntry(date: Date(), services: ServiceStatus.loadAll()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ServiceEntry>) -> Void) {
        let entry = ServiceEntry(date: Date(), services: ServiceStatus.loadAll())
        let next = Calendar.current.date(byAdding: .minute, value: 5, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Views

struct TDGServicesWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header
            HStack(spacing: 4) {
                Image(systemName: entry.hasError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                    .foregroundColor(entry.hasError ? .red : .green)
                    .font(.caption)
                Text("TDG Services")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
            }

            Divider()

            if entry.services.isEmpty {
                Text("No services")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(entry.services) { service in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(dotColor(service.status))
                            .frame(width: 6, height: 6)
                        Text(service.name)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer()
                        if let date = service.lastRunDate {
                            Text(date, style: .relative)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }

                    if service.status == "error", let err = service.last_error {
                        Text(err)
                            .font(.caption2)
                            .foregroundColor(.red)
                            .lineLimit(1)
                            .padding(.leading, 12)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func dotColor(_ status: String) -> Color {
        switch status {
        case "ok":      return .green
        case "error":   return .red
        case "running": return .yellow
        default:        return .gray
        }
    }
}

// MARK: - Widget

struct TDGServicesWidget: Widget {
    let kind = "TDGServicesWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            TDGServicesWidgetEntryView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("TDG Services")
        .description("Monitor your personal automation services.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
