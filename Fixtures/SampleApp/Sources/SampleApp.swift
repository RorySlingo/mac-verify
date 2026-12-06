import SwiftUI

@main
struct SampleApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var tally = Tally()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("\(tally.total)")
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .accessibilityIdentifier("total")
                Button("Add one") { tally.add(1) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("addButton")
            }
            .navigationTitle("macverify sample")
        }
    }
}
