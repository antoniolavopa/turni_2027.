// Turni 2027 – calcolo date e turni per i widget iPhone.

import SwiftUI

enum Turni {
    static let giorni = 365

    static let mesi = ["Gennaio", "Febbraio", "Marzo", "Aprile", "Maggio", "Giugno",
                       "Luglio", "Agosto", "Settembre", "Ottobre", "Novembre", "Dicembre"]
    static let mesiBrevi = ["gen", "feb", "mar", "apr", "mag", "giu",
                            "lug", "ago", "set", "ott", "nov", "dic"]
    static let lettere = ["L", "M", "M", "G", "V", "S", "D"]

    private static var utc: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private static let primo2027: Date = utc.date(from: DateComponents(year: 2027, month: 1, day: 1))!

    static func codici(_ squadra: String) -> [String] {
        (TurniDati.squadre[squadra] ?? "").split(separator: " ").map(String.init)
    }

    /// Giorno come numero (giorni dal 1/1/2027), senza problemi di fuso orario.
    static func numero(_ data: Date) -> Int {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: data)
        let d = utc.date(from: DateComponents(year: c.year, month: c.month, day: c.day))!
        return utc.dateComponents([.day], from: primo2027, to: d).day ?? 0
    }

    static func numero(anno: Int, mese: Int, giorno: Int) -> Int {
        let d = utc.date(from: DateComponents(year: anno, month: mese, day: giorno))!
        return utc.dateComponents([.day], from: primo2027, to: d).day ?? 0
    }

    /// (anno, mese 1-12, giorno) di un giorno-numero.
    static func data(_ n: Int) -> (anno: Int, mese: Int, giorno: Int) {
        let d = utc.date(byAdding: .day, value: n, to: primo2027)!
        let c = utc.dateComponents([.year, .month, .day], from: d)
        return (c.year!, c.month!, c.day!)
    }

    /// 0 = lunedì … 6 = domenica (il 1/1/2027 è venerdì).
    static func giornoSettimana(_ n: Int) -> Int { ((n + 4) % 7 + 7) % 7 }

    /// Il giorno da mostrare: oggi se è nel 2027, altrimenti il 1° gennaio o il 31 dicembre.
    static func riferimento(_ oggi: Int) -> Int { min(max(oggi, 0), giorni - 1) }

    static func sfondo(_ c: String) -> Color {
        switch c {
        case "1": return Color(esa: 0xFFE0B2)
        case "2": return Color(esa: 0xD6E4FF)
        case "3": return Color(esa: 0x3B3B98)
        case "C": return Color(esa: 0xD1F2EB)
        case "RO": return Color(esa: 0xDCEFD9)
        case "S": return Color(esa: 0xFFF6C7)
        case "D": return Color(esa: 0xFFE866)
        case "F": return Color(esa: 0xB7DFB0)
        case "FES": return Color(esa: 0xE5484D)
        case "ExFest": return Color(esa: 0xE2E4E9)
        default: return Color(esa: 0xF1F1F4)
        }
    }

    static func testo(_ c: String) -> Color {
        switch c {
        case "1": return Color(esa: 0xB45309)
        case "2": return Color(esa: 0x1D4ED8)
        case "3", "FES": return .white
        case "C": return Color(esa: 0x0F766E)
        case "RO": return Color(esa: 0x3F6212)
        case "S", "D": return Color(esa: 0x92400E)
        case "F": return Color(esa: 0x166534)
        case "ExFest": return Color(esa: 0x374151)
        default: return Color(esa: 0x6B7280)
        }
    }

    static func etichetta(_ c: String) -> String { c == "ExFest" ? "XF" : c }

    /// Nome del turno sotto le date del widget mese.
    static func nomeCella(_ c: String) -> String {
        switch c {
        case "1": return "Mattina"
        case "2": return "Pomeriggio"
        case "3": return "Notte"
        case "C": return "Centrale"
        case "R", "S", "D": return "Riposo"
        case "F": return "Fermata"
        case "FES": return "Festivo"
        case "RO": return "Rid. or."
        case "ExFest": return "Ex fest."
        default: return c
        }
    }

    static let ordineLegenda = ["1", "2", "3", "C", "R", "S", "D", "RO", "F", "FES", "ExFest"]

    static func nomeBreve(_ c: String) -> String {
        switch c {
        case "1": return "Mattina"
        case "2": return "Pomeriggio"
        case "3": return "Notte"
        case "C": return "Centrale"
        case "R": return "Riposo"
        case "RO": return "Rid. orario"
        case "S": return "Sabato"
        case "D": return "Domenica"
        case "F": return "Fermata"
        case "FES": return "Festivo"
        case "ExFest": return "Ex fest."
        default: return c
        }
    }

    private static func eLavoro(_ c: String) -> Bool { ["1", "2", "3", "C"].contains(c) }
    private static func eStacco(_ c: String) -> Bool { ["R", "S", "D"].contains(c) }

    private static let ordM = ["Primo", "Secondo", "Terzo", "Quarto", "Quinto", "Sesto", "Settimo", "Ottavo", "Nono", "Decimo"]
    private static let ordF = ["Prima", "Seconda", "Terza", "Quarta", "Quinta", "Sesta", "Settima", "Ottava", "Nona", "Decima"]

    /// Come nell'app: "Seconda mattina (su 4)", "Primo giorno di riposo (su 2)".
    static func frase(_ t: [String], _ i: Int) -> String {
        let c = t[i]
        func stesso(_ a: String, _ b: String) -> Bool {
            if eLavoro(a) || eLavoro(b) { return a == b }
            if eStacco(a) && eStacco(b) { return true }
            return a == b
        }
        var inizio = i
        var fine = i
        while inizio > 0 && stesso(t[inizio - 1], c) { inizio -= 1 }
        while fine < t.count - 1 && stesso(t[fine + 1], c) { fine += 1 }
        let n = i - inizio + 1
        let tot = fine - inizio + 1
        func o(_ f: Bool) -> String { (1...10).contains(n) ? (f ? ordF[n - 1] : ordM[n - 1]) : "\(n)°" }
        switch c {
        case "1": return "\(o(true)) mattina (su \(tot))"
        case "2": return "\(o(false)) pomeriggio (su \(tot))"
        case "3": return "\(o(true)) notte (su \(tot))"
        case "C": return "\(o(false)) giorno di centrale (su \(tot))"
        case "R": return "\(o(false)) giorno di riposo (su \(tot))"
        case "S": return "\(o(false)) giorno di riposo (su \(tot)) – sabato"
        case "D": return "\(o(false)) giorno di riposo (su \(tot)) – domenica"
        case "F": return "\(o(false)) giorno di fermata (su \(tot))"
        case "FES": return "Giorno festivo"
        case "RO": return "Riduzione orario (RO)"
        case "ExFest": return "Ex festività"
        default: return c
        }
    }

    static func rigaOggi(_ t: [String], oggi: Int) -> String {
        if t.count < giorni { return "Scegli la squadra: tieni premuto › Modifica widget" }
        if oggi < 0 { return "Il calendario 2027 parte dal 1° gennaio" }
        if oggi >= giorni { return "Calendario 2027 terminato" }
        return "Oggi: " + frase(t, oggi)
    }
}

// Colori dell'app (Tortora & Oro).
extension Color {
    init(esa: UInt32) {
        self.init(red: Double((esa >> 16) & 0xFF) / 255,
                  green: Double((esa >> 8) & 0xFF) / 255,
                  blue: Double(esa & 0xFF) / 255)
    }
    static let marrone = Color(esa: 0x4E3F31)
    static let avorio = Color(esa: 0xFBF7F1)
    static let oro = Color(esa: 0xC9A23F)
    static let oroChiaro = Color(esa: 0xF1D98B)
    static let oroScuro = Color(esa: 0x8A6A1F)
    static let grigioCaldo = Color(esa: 0x8A7D70)
    static let rossoOggi = Color(esa: 0xE5484D)
}
