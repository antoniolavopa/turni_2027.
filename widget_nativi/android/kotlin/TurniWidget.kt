package PACCHETTO

// Turni 2027 – parte comune dei widget Android (calcolo date e turni).
// File copiato da tool/configura_widget.dart: non modificarlo qui, ma in widget_nativi/.

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.TimeZone

internal object TurniWidget {
    private const val PRIMO_2027 = 20819L // giorni dal 1/1/1970 al 1/1/2027
    const val GIORNI = 365

    val mesi = arrayOf("Gennaio", "Febbraio", "Marzo", "Aprile", "Maggio", "Giugno",
        "Luglio", "Agosto", "Settembre", "Ottobre", "Novembre", "Dicembre")
    val mesiBrevi = arrayOf("gen", "feb", "mar", "apr", "mag", "giu",
        "lug", "ago", "set", "ott", "nov", "dic")

    val SETT_N = intArrayOf(R.id.s_n0, R.id.s_n1, R.id.s_n2, R.id.s_n3, R.id.s_n4, R.id.s_n5, R.id.s_n6)
    val SETT_T = intArrayOf(R.id.s_t0, R.id.s_t1, R.id.s_t2, R.id.s_t3, R.id.s_t4, R.id.s_t5, R.id.s_t6)
    val MESE_N = intArrayOf(R.id.m_n0, R.id.m_n1, R.id.m_n2, R.id.m_n3, R.id.m_n4, R.id.m_n5, R.id.m_n6, R.id.m_n7, R.id.m_n8, R.id.m_n9, R.id.m_n10, R.id.m_n11, R.id.m_n12, R.id.m_n13, R.id.m_n14, R.id.m_n15, R.id.m_n16, R.id.m_n17, R.id.m_n18, R.id.m_n19, R.id.m_n20, R.id.m_n21, R.id.m_n22, R.id.m_n23, R.id.m_n24, R.id.m_n25, R.id.m_n26, R.id.m_n27, R.id.m_n28, R.id.m_n29, R.id.m_n30, R.id.m_n31, R.id.m_n32, R.id.m_n33, R.id.m_n34, R.id.m_n35, R.id.m_n36, R.id.m_n37, R.id.m_n38, R.id.m_n39, R.id.m_n40, R.id.m_n41)
    val MESE_B = intArrayOf(R.id.m_b0, R.id.m_b1, R.id.m_b2, R.id.m_b3, R.id.m_b4, R.id.m_b5, R.id.m_b6, R.id.m_b7, R.id.m_b8, R.id.m_b9, R.id.m_b10, R.id.m_b11, R.id.m_b12, R.id.m_b13, R.id.m_b14, R.id.m_b15, R.id.m_b16, R.id.m_b17, R.id.m_b18, R.id.m_b19, R.id.m_b20, R.id.m_b21, R.id.m_b22, R.id.m_b23, R.id.m_b24, R.id.m_b25, R.id.m_b26, R.id.m_b27, R.id.m_b28, R.id.m_b29, R.id.m_b30, R.id.m_b31, R.id.m_b32, R.id.m_b33, R.id.m_b34, R.id.m_b35, R.id.m_b36, R.id.m_b37, R.id.m_b38, R.id.m_b39, R.id.m_b40, R.id.m_b41)
    val MESE_R = intArrayOf(R.id.m_r0, R.id.m_r1, R.id.m_r2, R.id.m_r3, R.id.m_r4, R.id.m_r5)

    /** Giorno come numero (giorni dal 1/1/1970), senza problemi di fuso orario. */
    fun giorno(anno: Int, mese: Int, g: Int): Long {
        val c = GregorianCalendar(TimeZone.getTimeZone("UTC"))
        c.clear()
        c.set(anno, mese - 1, g)
        return c.timeInMillis / 86_400_000L
    }

    fun oggi(): Long {
        val c = Calendar.getInstance()
        return giorno(c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
    }

    /** [anno, mese 1-12, giorno] di un giorno-numero. */
    fun data(e: Long): IntArray {
        val c = GregorianCalendar(TimeZone.getTimeZone("UTC"))
        c.timeInMillis = e * 86_400_000L
        return intArrayOf(c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
    }

    /** 0 = lunedì … 6 = domenica (il 1/1/1970 era giovedì). */
    fun giornoSettimana(e: Long): Int = (((e + 3) % 7 + 7) % 7).toInt()

    /** Indice nel calendario 2027 (0..364), oppure -1 se fuori dal 2027. */
    fun indice(e: Long): Int {
        val i = e - PRIMO_2027
        return if (i in 0 until GIORNI) i.toInt() else -1
    }

    /** Il giorno da mostrare: oggi se è nel 2027, altrimenti il 1° o il 31/12. */
    fun riferimento(): Long {
        val o = oggi()
        return when {
            o < PRIMO_2027 -> PRIMO_2027
            o >= PRIMO_2027 + GIORNI -> PRIMO_2027 + GIORNI - 1
            else -> o
        }
    }

    fun turni(dati: SharedPreferences): List<String> =
        (dati.getString("turni", "") ?: "").split(" ").filter { it.isNotEmpty() }

    fun squadra(dati: SharedPreferences): String = dati.getString("squadra", "") ?: ""

    fun sfondo(codice: String): Int = when (codice) {
        "1" -> R.drawable.turno_1
        "2" -> R.drawable.turno_2
        "3" -> R.drawable.turno_3
        "C" -> R.drawable.turno_c
        "R" -> R.drawable.turno_r
        "RO" -> R.drawable.turno_ro
        "S" -> R.drawable.turno_s
        "D" -> R.drawable.turno_d
        "F" -> R.drawable.turno_f
        "FES" -> R.drawable.turno_fes
        "ExFest" -> R.drawable.turno_exfest
        else -> R.drawable.turno_r
    }

    fun coloreTesto(codice: String): Int = when (codice) {
        "1" -> 0xFFB45309.toInt()
        "2" -> 0xFF1D4ED8.toInt()
        "3", "FES" -> 0xFFFFFFFF.toInt()
        "C" -> 0xFF0F766E.toInt()
        "RO" -> 0xFF3F6212.toInt()
        "S", "D" -> 0xFF92400E.toInt()
        "F" -> 0xFF166534.toInt()
        "ExFest" -> 0xFF374151.toInt()
        else -> 0xFF6B7280.toInt()
    }

    fun etichetta(codice: String): String = if (codice == "ExFest") "XF" else codice

    /** Nome del turno sotto le date del widget mese. */
    fun nomeCella(codice: String): String = when (codice) {
        "1" -> "Mattina"
        "2" -> "Pomeriggio"
        "3" -> "Notte"
        "C" -> "Centrale"
        "R", "S", "D" -> "Riposo"
        "F" -> "Fermata"
        "FES" -> "Festivo"
        "RO" -> "Rid. or."
        "ExFest" -> "Ex fest."
        else -> codice
    }

    val ordineLegenda = listOf("1", "2", "3", "C", "R", "S", "D", "RO", "F", "FES", "ExFest")

    fun nomeBreve(codice: String): String = when (codice) {
        "1" -> "Mattina"
        "2" -> "Pomer."
        "3" -> "Notte"
        "C" -> "Centrale"
        "R" -> "Riposo"
        "RO" -> "Rid. or."
        "S" -> "Sabato"
        "D" -> "Domen."
        "F" -> "Fermata"
        "FES" -> "Festivo"
        "ExFest" -> "Ex fest."
        else -> codice
    }

    private fun eLavoro(c: String) = c == "1" || c == "2" || c == "3" || c == "C"
    private fun eStacco(c: String) = c == "R" || c == "S" || c == "D"

    private val ordM = arrayOf("Primo", "Secondo", "Terzo", "Quarto", "Quinto", "Sesto", "Settimo", "Ottavo", "Nono", "Decimo")
    private val ordF = arrayOf("Prima", "Seconda", "Terza", "Quarta", "Quinta", "Sesta", "Settima", "Ottava", "Nona", "Decima")

    /** Come nell'app: "Seconda mattina (su 4)", "Primo giorno di riposo (su 2)". */
    fun frase(t: List<String>, i: Int): String {
        val c = t[i]
        fun stesso(a: String, b: String): Boolean = when {
            eLavoro(a) || eLavoro(b) -> a == b
            eStacco(a) && eStacco(b) -> true
            else -> a == b
        }
        var inizio = i
        var fine = i
        while (inizio > 0 && stesso(t[inizio - 1], c)) inizio--
        while (fine < t.size - 1 && stesso(t[fine + 1], c)) fine++
        val n = i - inizio + 1
        val tot = fine - inizio + 1
        fun o(f: Boolean) = if (n in 1..10) (if (f) ordF[n - 1] else ordM[n - 1]) else "$n°"
        return when (c) {
            "1" -> "${o(true)} mattina (su $tot)"
            "2" -> "${o(false)} pomeriggio (su $tot)"
            "3" -> "${o(true)} notte (su $tot)"
            "C" -> "${o(false)} giorno di centrale (su $tot)"
            "R" -> "${o(false)} giorno di riposo (su $tot)"
            "S" -> "${o(false)} giorno di riposo (su $tot) – sabato"
            "D" -> "${o(false)} giorno di riposo (su $tot) – domenica"
            "F" -> "${o(false)} giorno di fermata (su $tot)"
            "FES" -> "Giorno festivo"
            "RO" -> "Riduzione orario (RO)"
            "ExFest" -> "Ex festività"
            else -> c
        }
    }

    /** Riga in basso: il turno di oggi, o un messaggio se oggi non è nel 2027. */
    fun rigaOggi(t: List<String>): String {
        val i = indice(oggi())
        return when {
            t.size < GIORNI -> "Apri l'app e scegli la tua squadra"
            i >= 0 -> "Oggi: " + frase(t, i)
            oggi() < giorno(2027, 1, 1) -> "Il calendario 2027 parte dal 1° gennaio"
            else -> "Calendario 2027 terminato"
        }
    }

    fun apriApp(context: Context, indirizzo: String): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse(indirizzo))

    /** Aggiorna di nuovo il widget a un'ora precisa (es. mezzanotte o fine mensa). */
    fun programmaAggiornamento(context: Context, classe: Class<*>, codice: Int, quando: Long?) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val ids = AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, classe))
        val intent = Intent(context, classe)
            .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        val pi = PendingIntent.getBroadcast(context, codice, intent, flags)
        if (quando == null || ids.isEmpty()) {
            am.cancel(pi)
        } else {
            am.set(AlarmManager.RTC, quando, pi)
        }
    }

    /** Millisecondi della prossima mezzanotte (+5 secondi). */
    fun prossimaMezzanotte(): Long {
        val c = Calendar.getInstance()
        c.add(Calendar.DAY_OF_MONTH, 1)
        c.set(Calendar.HOUR_OF_DAY, 0)
        c.set(Calendar.MINUTE, 0)
        c.set(Calendar.SECOND, 5)
        c.set(Calendar.MILLISECOND, 0)
        return c.timeInMillis
    }


    // ---- Frecce ‹ › : spostamento di settimane / mesi rispetto a oggi ----
    const val AZIONE_SPOSTA = "turni2027.widget.SPOSTA"
    const val SETTIMANA = "settimana"
    const val MESE = "mese"
    private const val PREF_SPOST = "turni_widget_spostamenti"

    /** Spostamento salvato (vale solo per oggi: a mezzanotte si torna a 0). */
    fun spostamento(context: Context, tipo: String): Int {
        val p = context.getSharedPreferences(PREF_SPOST, Context.MODE_PRIVATE)
        return if (p.getLong("giorno_$tipo", -1L) == oggi()) p.getInt("spost_$tipo", 0) else 0
    }

    fun lunediRiferimento(): Long {
        val rif = riferimento()
        return rif - giornoSettimana(rif)
    }

    fun meseRiferimento(): Int = data(riferimento())[1]

    /** Spostamento minimo e massimo per restare nel calendario 2027. */
    fun limiti(tipo: String): Pair<Int, Int> {
        return if (tipo == MESE) {
            val m = meseRiferimento()
            Pair(1 - m, 12 - m)
        } else {
            val l0 = lunediRiferimento()
            val primoLun = PRIMO_2027 - giornoSettimana(PRIMO_2027)
            val ultimo = PRIMO_2027 + GIORNI - 1
            val ultimoLun = ultimo - giornoSettimana(ultimo)
            Pair(((primoLun - l0) / 7).toInt(), ((ultimoLun - l0) / 7).toInt())
        }
    }

    fun sposta(context: Context, tipo: String, passo: Int) {
        val (minimo, massimo) = limiti(tipo)
        val nuovo = if (passo == 0) 0 else (spostamento(context, tipo) + passo).coerceIn(minimo, massimo)
        context.getSharedPreferences(PREF_SPOST, Context.MODE_PRIVATE).edit()
            .putInt("spost_$tipo", nuovo)
            .putLong("giorno_$tipo", oggi())
            .apply()
    }

    private fun azione(context: Context, classe: Class<*>, passo: Int, codice: Int): PendingIntent {
        val intent = Intent(context, classe).setAction(AZIONE_SPOSTA).putExtra("passo", passo)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, codice, intent, flags)
    }

    /** Collega le frecce ‹ › e "↺ Oggi". */
    fun frecce(context: Context, v: RemoteViews, classe: Class<*>,
               indietro: Int, avanti: Int, oggiBtn: Int,
               spost: Int, minimo: Int, massimo: Int, codice: Int) {
        v.setOnClickPendingIntent(indietro, azione(context, classe, -1, codice + 1))
        v.setOnClickPendingIntent(avanti, azione(context, classe, 1, codice + 2))
        v.setOnClickPendingIntent(oggiBtn, azione(context, classe, 0, codice + 3))
        v.setViewVisibility(indietro, if (spost > minimo) View.VISIBLE else View.INVISIBLE)
        v.setViewVisibility(avanti, if (spost < massimo) View.VISIBLE else View.INVISIBLE)
        v.setViewVisibility(oggiBtn, if (spost != 0) View.VISIBLE else View.GONE)
    }

}
