import SwiftUI

@main
struct TDGServicesApp: App {
    var body: some Scene {
        MenuBarExtra {
            StatusView()
        } label: {
            Image(systemName: "circle.grid.2x2.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
