// Widget "Mensa 30′": tocca e si apre l'app con il timer della mensa già partito.
// (Con l'Apple ID gratuito il widget non può avviare il timer da solo.)

import SwiftUI
import WidgetKit

struct VoceMensa: TimelineEntry {
    let date: Date
}

struct ProviderMensa: TimelineProvider {
    func placeholder(in context: Context) -> VoceMensa { VoceMensa(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (VoceMensa) -> Void) {
        completion(VoceMensa(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<VoceMensa>) -> Void) {
        completion(Timeline(entries: [VoceMensa(date: .now)], policy: .never))
    }
}

struct VistaMensa: View {
    var body: some View {
        VStack(spacing: 4) {
            Text("🍽  Mensa")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.oroChiaro)
            Text("30:00")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Color.avorio)
            Text("Pausa di 30 minuti")
                .font(.system(size: 11))
                .foregroundStyle(Color(esa: 0xDCD3C8))
            Text("▶  Avvia")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.marrone)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 17)
                        .fill(LinearGradient(colors: [Color.oroChiaro, Color.oro],
                                             startPoint: .top, endPoint: .bottom))
                )
                .padding(.top, 4)
        }
    }
}

struct MensaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MensaTimer", provider: ProviderMensa()) { _ in
            VistaMensa()
                .containerBackground(for: .widget) { SfondoWidget(scuro: true) }
                .widgetURL(URL(string: "turni2027://mensa?homeWidget"))
        }
        .configurationDisplayName("Mensa 30′")
        .description("Tocca per avviare il timer della mensa.")
        .supportedFamilies([.systemSmall])
    }
}
