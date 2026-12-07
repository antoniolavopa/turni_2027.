package PACCHETTO

// Widget "Calendario – mese" (misura grande).

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class WidgetCalendarioMese : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val t = TurniWidget.turni(widgetData)
        val ok = t.size >= TurniWidget.GIORNI
        val sq = TurniWidget.squadra(widgetData)
        val oggi = TurniWidget.oggi()
        val rif = TurniWidget.data(TurniWidget.riferimento())
        val anno = rif[0]
        val mese = rif[1]
        val primo = TurniWidget.giorno(anno, mese, 1)
        val giorniMese = (TurniWidget.giorno(if (mese == 12) anno + 1 else anno, if (mese == 12) 1 else mese + 1, 1) - primo).toInt()
        val scarto = TurniWidget.giornoSettimana(primo)
        val righe = (scarto + giorniMese + 6) / 7

        // Codici presenti nel mese, per la legenda.
        val presenti = HashSet<String>()
        if (ok) for (g in 0 until giorniMese) {
            val i = TurniWidget.indice(primo + g)
            if (i >= 0) presenti.add(t[i])
        }
        val legenda = TurniWidget.ordineLegenda.filter { it in presenti }

        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_mese)
            v.setTextViewText(R.id.m_titolo, "${TurniWidget.mesi[mese - 1]} $anno")
            v.setTextViewText(R.id.m_squadra, if (sq.isEmpty()) "" else "Squadra $sq")
            for (r in 0 until 6) {
                v.setViewVisibility(TurniWidget.MESE_R[r], if (r < righe) View.VISIBLE else View.GONE)
            }
            for (k in 0 until 42) {
                val g = k - scarto
                if (g < 0 || g >= giorniMese) {
                    v.setTextViewText(TurniWidget.MESE_N[k], "")
                    v.setInt(TurniWidget.MESE_N[k], "setBackgroundResource", R.drawable.vuoto)
                    v.setViewVisibility(TurniWidget.MESE_B[k], View.INVISIBLE)
                    continue
                }
                val e = primo + g
                val eOggi = e == oggi
                v.setTextViewText(TurniWidget.MESE_N[k], (g + 1).toString())
                v.setInt(TurniWidget.MESE_N[k], "setBackgroundResource",
                    if (eOggi) R.drawable.oggi_cerchio else R.drawable.vuoto)
                v.setTextColor(TurniWidget.MESE_N[k], when {
                    eOggi -> 0xFFFFFFFF.toInt()
                    k % 7 == 6 -> 0xFFE5484D.toInt()
                    else -> 0xFF4E3F31.toInt()
                })
                val i = TurniWidget.indice(e)
                if (ok && i >= 0) {
                    v.setViewVisibility(TurniWidget.MESE_B[k], View.VISIBLE)
                    v.setInt(TurniWidget.MESE_B[k], "setBackgroundResource", TurniWidget.sfondo(t[i]))
                } else {
                    v.setViewVisibility(TurniWidget.MESE_B[k], View.INVISIBLE)
                }
            }
            for (k in 0 until 10) {
                if (k < legenda.size) {
                    val c = legenda[k]
                    v.setViewVisibility(TurniWidget.MESE_LEG[k], View.VISIBLE)
                    v.setTextViewText(TurniWidget.MESE_LEG[k], "${TurniWidget.etichetta(c)} ${TurniWidget.nomeBreve(c)}")
                    v.setTextColor(TurniWidget.MESE_LEG[k], TurniWidget.coloreTesto(c))
                    v.setInt(TurniWidget.MESE_LEG[k], "setBackgroundResource", TurniWidget.sfondo(c))
                } else {
                    v.setViewVisibility(TurniWidget.MESE_LEG[k], View.INVISIBLE)
                }
            }
            v.setTextViewText(R.id.m_oggi, TurniWidget.rigaOggi(t))
            v.setOnClickPendingIntent(R.id.m_radice,
                TurniWidget.apriApp(context, "turni2027://calendario?homeWidget"))
            appWidgetManager.updateAppWidget(id, v)
        }
        TurniWidget.programmaAggiornamento(context, WidgetCalendarioMese::class.java, 7202,
            TurniWidget.prossimaMezzanotte())
    }
}
