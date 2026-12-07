// Widget "Calendario turni": settimana (media) e mese (grande).
// Con l'Apple ID gratuito il widget non può leggere i dati dell'app,
// quindi la squadra si sceglie dal widget: tieni premuto › Modifica widget.

import AppIntents
import SwiftUI
import WidgetKit

enum SquadraScelta: String, AppEnum, CaseIterable {
    case AS, AO, BS, BO, CS, CO, DS, DO, ES
    case AS12 = "AS-12", AO12 = "AO-12", BS12 = "BS-12"
    case ASC = "AS-C", AOC = "AO-C", BSC = "BS-C"

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Squadra"
    static let caseDisplayRepresentations: [SquadraScelta: DisplayRepresentation] = [
        .AS: "AS", .AO: "AO", .BS: "BS", .BO: "BO", .CS: "CS", .CO: "CO",
        .DS: "DS", .DO: "DO", .ES: "ES",
        .AS12: "AS-12", .AO12: "AO-12", .BS12: "BS-12",
        .ASC: "AS-C", .AOC: "AO-C", .BSC: "BS-C",
    ]
}

struct SceltaSquadraIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Squadra"
    static let description = IntentDescription("Scegli la squadra da mostrare nel calendario.")

    @Parameter(title: "Squadra", default: .AS)
    var squadra: SquadraScelta

    init() {}
}

struct VoceCalendario: TimelineEntry {
    let date: Date
    let squadra: String
}

struct ProviderCalendario: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VoceCalendario {
        VoceCalendario(date: .now, squadra: "AS")
    }

    func snapshot(for configuration: SceltaSquadraIntent, in context: Context) async -> VoceCalendario {
        VoceCalendario(date: .now, squadra: configuration.squadra.rawValue)
    }

    func timeline(for configuration: SceltaSquadraIntent, in context: Context) async -> Timeline<VoceCalendario> {
        let sq = configuration.squadra.rawValue
        let cal = Calendar.current
        let inizio = cal.startOfDay(for: .now)
        var voci = [VoceCalendario(date: .now, squadra: sq)]
        // Una voce per ogni mezzanotte della prossima settimana.
        for k in 1...7 {
            if let d = cal.date(byAdding: .day, value: k, to: inizio) {
                voci.append(VoceCalendario(date: d, squadra: sq))
            }
        }
        return Timeline(entries: voci, policy: .atEnd)
    }
}

struct CalendarioWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "CalendarioTurni",
                               intent: SceltaSquadraIntent.self,
                               provider: ProviderCalendario()) { voce in
            VistaCalendario(voce: voce)
                .containerBackground(for: .widget) { SfondoWidget(scuro: false) }
                .widgetURL(URL(string: "turni2027://calendario?homeWidget"))
        }
        .configurationDisplayName("Calendario turni")
        .description("Media: la settimana. Grande: il mese. Tieni premuto › Modifica widget per scegliere la squadra.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// Sfondo avorio (o marrone) con cornice d'oro.
struct SfondoWidget: View {
    let scuro: Bool
    var body: some View {
        ZStack {
            if scuro {
                LinearGradient(colors: [Color(esa: 0x5C4A3A), Color(esa: 0x3F3328)],
                               startPoint: .top, endPoint: .bottom)
            } else {
                Color.avorio
            }
            ContainerRelativeShape().stroke(Color.oro, lineWidth: 4)
        }
    }
}

struct VistaCalendario: View {
    let voce: VoceCalendario
    @Environment(\.widgetFamily) private var famiglia

    var body: some View {
        let t = Turni.codici(voce.squadra)
        let oggi = Turni.numero(voce.date)
        if famiglia == .systemLarge {
            VistaMese(squadra: voce.squadra, t: t, oggi: oggi)
        } else {
            VistaSettimana(squadra: voce.squadra, t: t, oggi: oggi)
        }
    }
}

struct Capsula: View {
    let codice: String
    var body: some View {
        Text(Turni.etichetta(codice))
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Turni.testo(codice))
            .frame(maxWidth: .infinity, minHeight: 22, maxHeight: 22)
            .background(RoundedRectangle(cornerRadius: 7).fill(Turni.sfondo(codice)))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Turni.testo(codice).opacity(0.4), lineWidth: 1))
    }
}

struct NumeroGiorno: View {
    let numero: Int
    let eOggi: Bool
    var domenica = false
    var lato: CGFloat = 26
    var body: some View {
        Text("\(numero)")
            .font(.system(size: lato * 0.54, weight: eOggi ? .bold : .semibold))
            .foregroundStyle(eOggi ? Color.white : (domenica ? Color.rossoOggi : Color.marrone))
            .frame(width: lato, height: lato)
            .background(Circle().fill(eOggi ? Color.rossoOggi : Color.clear))
    }
}

struct VistaSettimana: View {
    let squadra: String
    let t: [String]
    let oggi: Int

    var body: some View {
        let rif = Turni.riferimento(oggi)
        let lunedi = rif - Turni.giornoSettimana(rif)
        let a = Turni.data(lunedi)
        let b = Turni.data(lunedi + 6)
        let periodo = a.mese == b.mese
            ? "\(a.giorno) – \(b.giorno) \(Turni.mesiBrevi[b.mese - 1])"
            : "\(a.giorno) \(Turni.mesiBrevi[a.mese - 1]) – \(b.giorno) \(Turni.mesiBrevi[b.mese - 1])"
        VStack(spacing: 6) {
            HStack {
                Text("Squadra \(squadra)").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.marrone)
                Spacer()
                Text(periodo).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.oroScuro)
            }
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { k in
                    let n = lunedi + k
                    VStack(spacing: 3) {
                        Text(Turni.lettere[k])
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(k == 6 ? Color.rossoOggi : Color.grigioCaldo)
                        NumeroGiorno(numero: Turni.data(n).giorno, eOggi: n == oggi)
                        if n >= 0 && n < Turni.giorni && t.count >= Turni.giorni {
                            Capsula(codice: t[n])
                        } else {
                            Color.clear.frame(height: 22)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text(Turni.rigaOggi(t, oggi: oggi))
                .font(.system(size: 12))
                .foregroundStyle(Color.marrone)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

struct VistaMese: View {
    let squadra: String
    let t: [String]
    let oggi: Int

    var body: some View {
        let rif = Turni.data(Turni.riferimento(oggi))
        let primo = Turni.numero(anno: rif.anno, mese: rif.mese, giorno: 1)
        let giorniMese = Turni.numero(anno: rif.mese == 12 ? rif.anno + 1 : rif.anno,
                                      mese: rif.mese == 12 ? 1 : rif.mese + 1, giorno: 1) - primo
        let scarto = Turni.giornoSettimana(primo)
        let righe = (scarto + giorniMese + 6) / 7
        let ok = t.count >= Turni.giorni
        let presenti = Set(ok ? (0..<giorniMese).map { t[primo + $0] } : [])
        let legenda = Turni.ordineLegenda.filter { presenti.contains($0) }

        VStack(spacing: 4) {
            HStack {
                Text("\(Turni.mesi[rif.mese - 1]) \(String(rif.anno))")
                    .font(.system(size: 17, weight: .bold)).foregroundStyle(Color.marrone)
                Spacer()
                Text("Squadra \(squadra)").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.oroScuro)
            }
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { k in
                    Text(Turni.lettere[k])
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(k == 6 ? Color.rossoOggi : Color.grigioCaldo)
                        .frame(maxWidth: .infinity)
                }
            }
            VStack(spacing: 2) {
                ForEach(0..<righe, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { c in
                            let g = r * 7 + c - scarto
                            VStack(spacing: 2) {
                                if g >= 0 && g < giorniMese {
                                    NumeroGiorno(numero: g + 1, eOggi: primo + g == oggi, domenica: c == 6, lato: 22)
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(ok ? Turni.sfondo(t[primo + g]) : Color.clear)
                                        .overlay(RoundedRectangle(cornerRadius: 3)
                                            .stroke(ok ? Turni.testo(t[primo + g]).opacity(0.4) : Color.clear, lineWidth: 1))
                                        .frame(height: 6)
                                        .padding(.horizontal, 4)
                                } else {
                                    Color.clear.frame(height: 30)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
            Text(Turni.rigaOggi(t, oggi: oggi))
                .font(.system(size: 12))
                .foregroundStyle(Color.marrone)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            // Legenda: solo i turni presenti nel mese.
            let righeLeg = stride(from: 0, to: legenda.count, by: 5).map { Array(legenda[$0..<min($0 + 5, legenda.count)]) }
            ForEach(0..<righeLeg.count, id: \.self) { r in
                HStack(spacing: 4) {
                    ForEach(righeLeg[r], id: \.self) { c in
                        Text("\(Turni.etichetta(c)) \(Turni.nomeBreve(c))")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Turni.testo(c))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.horizontal, 4)
                            .frame(maxWidth: .infinity, minHeight: 16)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Turni.sfondo(c)))
                    }
                    ForEach(0..<(5 - righeLeg[r].count), id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity, minHeight: 16)
                    }
                }
            }
        }
    }
}
