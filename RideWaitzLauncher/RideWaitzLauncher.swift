import WidgetKit
import SwiftUI

@main
struct RideWaitzLauncher: Widget {
    let kind: String = "RideWaitzLauncher"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            RideWaitzLauncherView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
        .configurationDisplayName("RideWaitZ Launcher")
        .description("Launch RideWaitZ quickly.")
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        let entry = SimpleEntry(date: Date())
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let timeline = Timeline(entries: [SimpleEntry(date: Date())], policy: .never)
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
}

struct RideWaitzLauncherView: View {
    @Environment(\.widgetRenderingMode) private var widgetRenderingMode
    var entry: SimpleEntry

    var body: some View {
        ZStack {
            if widgetRenderingMode == .fullColor {
                Image("LauncherLogoColor")
                    .resizable()
                    .scaledToFit()
            } else {
                Image("LauncherLogoTintable")
                    .resizable()
                    .scaledToFit()
                    .widgetAccentable()
            }
        }
    }
}
