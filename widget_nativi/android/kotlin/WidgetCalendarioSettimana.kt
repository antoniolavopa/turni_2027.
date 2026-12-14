package PACCHETTO

// Widget "Calendario – settimana" (misura media), con le frecce ‹ › per
// cambiare settimana e "↺ Oggi" per tornare a quella di oggi.

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class WidgetCalendarioSettimana : HomeWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == TurniWidget.AZIONE_SPOSTA) {
            TurniWidget.sposta(context, TurniWidget.SETTIMANA, intent.getIntExtra("passo", 0))
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, WidgetCalendarioSettimana::class.java))
            onUpdate(context, mgr, ids, HomeWidgetPlugin.getData(context))
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val t = TurniWidget.turni(widgetData)
        val sq = TurniWidget.squadra(widgetData)
        val oggi = TurniWidget.oggi()
        val spost = TurniWidget.spostamento(context, TurniWidget.SETTIMANA)
        val (minimo, massimo) = TurniWidget.limiti(TurniWidget.SETTIMANA)
        val lunedi = TurniWidget.lunediRiferimento() + 7L * spost
        val a = TurniWidget.data(lunedi)
        val b = TurniWidget.data(lunedi + 6)
        val periodo = if (a[1] == b[1]) "${a[2]} – ${b[2]} ${TurniWidget.mesiBrevi[b[1] - 1]}"
        else "${a[2]} ${TurniWidget.mesiBrevi[a[1] - 1]} – ${b[2]} ${TurniWidget.mesiBrevi[b[1] - 1]}"

        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_settimana)
            v.setTextViewText(R.id.s_titolo, periodo)
            v.setTextViewText(R.id.s_squadra, if (sq.isEmpty()) "" else "Squadra $sq")
            for (k in 0 until 7) {
                val e = lunedi + k
                val g = TurniWidget.data(e)
                val eOggi = e == oggi
                v.setTextViewText(TurniWidget.SETT_N[k], g[2].toString())
                v.setInt(TurniWidget.SETT_N[k], "setBackgroundResource",
                    if (eOggi) R.drawable.oggi_cerchio else R.drawable.vuoto)
                v.setTextColor(TurniWidget.SETT_N[k], if (eOggi) 0xFFFFFFFF.toInt() else 0xFF4E3F31.toInt())
                val i = TurniWidget.indice(e)
                if (i >= 0 && t.size >= TurniWidget.GIORNI) {
                    val c = t[i]
                    v.setViewVisibility(TurniWidget.SETT_T[k], View.VISIBLE)
                    v.setTextViewText(TurniWidget.SETT_T[k], TurniWidget.nomeCella(c))
                    v.setTextColor(TurniWidget.SETT_T[k], TurniWidget.coloreTesto(c))
                    v.setInt(TurniWidget.SETT_T[k], "setBackgroundResource", TurniWidget.sfondo(c))
                } else {
                    v.setViewVisibility(TurniWidget.SETT_T[k], View.INVISIBLE)
                }
            }
            v.setTextViewText(R.id.s_oggi,
                if (spost == 0) TurniWidget.rigaOggi(t) else "Tocca ↺ Oggi per tornare a questa settimana")
            TurniWidget.frecce(context, v, WidgetCalendarioSettimana::class.java,
                R.id.s_indietro, R.id.s_avanti, R.id.s_oggi_btn, spost, minimo, massimo, 8100)
            v.setOnClickPendingIntent(R.id.s_radice,
                TurniWidget.apriApp(context, "turni2027://calendario?homeWidget"))
            appWidgetManager.updateAppWidget(id, v)
        }
        TurniWidget.programmaAggiornamento(context, WidgetCalendarioSettimana::class.java, 7201,
            TurniWidget.prossimaMezzanotte())
    }
}
