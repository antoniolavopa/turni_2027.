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
    var spostSettimana = 0
    var spostMese = 0
}

// ---- Frecce ‹ › : settimane / mesi spostati rispetto a oggi ----
// Il valore resta salvato solo per la giornata: a mezzanotte si torna a oggi.

enum Spostamento {
    static let settimana = "settimana"
    static let mese = "mese"

    static func valore(_ tipo: String, oggi: Int) -> Int {
        let d = UserDefaults.standard
        guard d.object(forKey: "giorno_\(tipo)") as? Int == oggi else { return 0 }
        return d.integer(forKey: "spost_\(tipo)")
    }

    static func lunediRiferimento(_ oggi: Int) -> Int {
        let rif = Turni.riferimento(oggi)
        return rif - Turni.giornoSettimana(rif)
    }

    static func limiti(_ tipo: String, oggi: Int) -> (Int, Int) {
        if tipo == mese {
            let m = Turni.data(Turni.riferimento(oggi)).mese
            return (1 - m, 12 - m)
        }
        let l0 = lunediRiferimento(oggi)
        let primoLun = 0 - Turni.giornoSettimana(0)
        let ultimo = Turni.giorni - 1
        let ultimoLun = ultimo - Turni.giornoSettimana(ultimo)
        return ((primoLun - l0) / 7, (ultimoLun - l0) / 7)
    }

    static func sposta(_ tipo: String, passo: Int) {
        let oggi = Turni.numero(Date())
        let (minimo, massimo) = limiti(tipo, oggi: oggi)
        let nuovo = passo == 0 ? 0 : min(max(valore(tipo, oggi: oggi) + passo, minimo), massimo)
        UserDefaults.standard.set(nuovo, forKey: "spost_\(tipo)")
        UserDefaults.standard.set(oggi, forKey: "giorno_\(tipo)")
    }
}

struct CambiaPeriodoIntent: AppIntent {
    static let title: LocalizedStringResource = "Cambia periodo"
    static let isDiscoverable = false

    @Parameter(title: "Tipo") var tipo: String
    @Parameter(title: "Passo") var passo: Int

    init() {}
    init(tipo: String, passo: Int) {
        self.tipo = tipo
        self.passo = passo
    }

    func perform() async throws -> some IntentResult {
        Spostamento.sposta(tipo, passo: passo)
        return .result()
    }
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
        let oggi = Turni.numero(Date())
        var voci = [VoceCalendario(date: .now, squadra: sq,
                                   spostSettimana: Spostamento.valore(Spostamento.settimana, oggi: oggi),
                                   spostMese: Spostamento.valore(Spostamento.mese, oggi: oggi))]
        // Una voce per ogni mezzanotte della prossima settimana (si torna a oggi).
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
            VistaMese(squadra: voce.squadra, t: t, oggi: oggi, spost: voce.spostMese)
        } else {
            VistaSettimana(squadra: voce.squadra, t: t, oggi: oggi, spost: voce.spostSettimana)
        }
    }
}

/// ‹ Titolo › (↺ Oggi) ............ Squadra XX
struct Intestazione: View {
    let titolo: String
    let dimensione: CGFloat
    let squadra: String
    let tipo: String
    let spost: Int
    let minimo: Int
    let massimo: Int

    var body: some View {
        HStack(spacing: 6) {
            Freccia(simbolo: "chevron.left", attiva: spost > minimo, intent: CambiaPeriodoIntent(tipo: tipo, passo: -1))
            Text(titolo)
                .font(.system(size: dimensione, weight: .bold))
                .foregroundStyle(Color.marrone)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Freccia(simbolo: "chevron.right", attiva: spost < massimo, intent: CambiaPeriodoIntent(tipo: tipo, passo: 1))
            if spost != 0 {
                Button(intent: CambiaPeriodoIntent(tipo: tipo, passo: 0)) {
                    Text("↺ Oggi")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Color.avorio)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.marrone))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 4)
            Text("Squadra \(squadra)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.oroScuro)
                .lineLimit(1)
        }
    }
}

struct Freccia: View {
    let simbolo: String
    let attiva: Bool
    let intent: CambiaPeriodoIntent

    var body: some View {
        Button(intent: intent) {
            Image(systemName: simbolo)
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(Color.marrone)
                .frame(width: 24, height: 24)
                .background(Circle().fill(LinearGradient(colors: [Color.oroChiaro, Color.oro],
                                                         startPoint: .top, endPoint: .bottom)))
        }
        .buttonStyle(.plain)
        .opacity(attiva ? 1 : 0)
        .disabled(!attiva)
    }
}

struct Capsula: View {
    let codice: String
    var body: some View {
        Text(Turni.nomeCella(codice))
            .font(.system(size: 10, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Turni.testo(codice))
            .frame(maxWidth: .infinity, minHeight: 22, maxHeight: 22)
            .padding(.horizontal, 1)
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
    let spost: Int

    var body: some View {
        let limiti = Spostamento.limiti(Spostamento.settimana, oggi: oggi)
        let lunedi = Spostamento.lunediRiferimento(oggi) + 7 * spost
        let a = Turni.data(lunedi)
        let b = Turni.data(lunedi + 6)
        let periodo = a.mese == b.mese
            ? "\(a.giorno) – \(b.giorno) \(Turni.mesiBrevi[b.mese - 1])"
            : "\(a.giorno) \(Turni.mesiBrevi[a.mese - 1]) – \(b.giorno) \(Turni.mesiBrevi[b.mese - 1])"
        VStack(spacing: 6) {
            Intestazione(titolo: periodo, dimensione: 14, squadra: squadra, tipo: Spostamento.settimana,
                         spost: spost, minimo: limiti.0, massimo: limiti.1)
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
            Text(spost == 0 ? Turni.rigaOggi(t, oggi: oggi) : "Tocca ↺ Oggi per tornare a questa settimana")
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
    let spost: Int

    var body: some View {
        let limiti = Spostamento.limiti(Spostamento.mese, oggi: oggi)
        let anno = 2027
        let mese = Turni.data(Turni.riferimento(oggi)).mese + spost
        let primo = Turni.numero(anno: anno, mese: mese, giorno: 1)
        let giorniMese = Turni.numero(anno: mese == 12 ? anno + 1 : anno,
                                      mese: mese == 12 ? 1 : mese + 1, giorno: 1) - primo
        let scarto = Turni.giornoSettimana(primo)
        let righe = (scarto + giorniMese + 6) / 7
        let ok = t.count >= Turni.giorni

        VStack(spacing: 4) {
            Intestazione(titolo: "\(Turni.mesi[mese - 1]) \(String(anno))", dimensione: 16, squadra: squadra,
                         tipo: Spostamento.mese, spost: spost, minimo: limiti.0, massimo: limiti.1)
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
                                    NumeroGiorno(numero: g + 1, eOggi: primo + g == oggi, domenica: c == 6, lato: 20)
                                    if ok {
                                        let codice = t[primo + g]
                                        Text(Turni.nomeCella(codice))
                                            .font(.system(size: 8, weight: .heavy))
                                            .foregroundStyle(Turni.testo(codice))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.6)
                                            .frame(maxWidth: .infinity, minHeight: 15, maxHeight: 15)
                                            .background(RoundedRectangle(cornerRadius: 5).fill(Turni.sfondo(codice)))
                                            .overlay(RoundedRectangle(cornerRadius: 5)
                                                .stroke(Turni.testo(codice).opacity(0.35), lineWidth: 1))
                                            .padding(.horizontal, 1.5)
                                    } else {
                                        Color.clear.frame(height: 15)
                                    }
                                } else {
                                    Color.clear.frame(height: 37)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
            Text(spost == 0 ? Turni.rigaOggi(t, oggi: oggi) : "Tocca ↺ Oggi per tornare al mese corrente")
                .font(.system(size: 12))
                .foregroundStyle(Color.marrone)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}
