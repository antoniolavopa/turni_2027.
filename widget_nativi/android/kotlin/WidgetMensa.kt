package PACCHETTO

// Widget "Mensa 30′" (misura piccola): avvia il timer della mensa.

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class WidgetMensa : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val fine = (widgetData.getString("mensa_fine", "") ?: "").toLongOrNull() ?: 0L
        val ora = System.currentTimeMillis()
        val attivo = fine > ora

        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_mensa)
            if (attivo) {
                v.setViewVisibility(R.id.mensa_fisso, View.GONE)
                v.setViewVisibility(R.id.mensa_crono, View.VISIBLE)
                v.setChronometer(R.id.mensa_crono, SystemClock.elapsedRealtime() + (fine - ora), null, true)
                if (Build.VERSION.SDK_INT >= 24) v.setChronometerCountDown(R.id.mensa_crono, true)
                val hhmm = SimpleDateFormat("HH:mm", Locale.ITALY).format(Date(fine))
                v.setTextViewText(R.id.mensa_stato, "IN CORSO · fine $hhmm")
                v.setTextViewText(R.id.mensa_bottone, "Apri timer")
                v.setOnClickPendingIntent(R.id.mensa_bottone,
                    TurniWidget.apriApp(context, "turni2027://timer?homeWidget"))
            } else {
                v.setChronometer(R.id.mensa_crono, SystemClock.elapsedRealtime(), null, false)
                v.setViewVisibility(R.id.mensa_crono, View.GONE)
                v.setViewVisibility(R.id.mensa_fisso, View.VISIBLE)
                v.setTextViewText(R.id.mensa_stato, "Pausa di 30 minuti")
                v.setTextViewText(R.id.mensa_bottone, "▶  Avvia")
                v.setOnClickPendingIntent(R.id.mensa_bottone,
                    TurniWidget.apriApp(context, "turni2027://mensa?homeWidget"))
            }
            v.setOnClickPendingIntent(R.id.mensa_radice,
                TurniWidget.apriApp(context, "turni2027://apri?homeWidget"))
            appWidgetManager.updateAppWidget(id, v)
        }
        // A fine pausa il widget torna da solo su "Avvia".
        TurniWidget.programmaAggiornamento(context, WidgetMensa::class.java, 7203,
            if (attivo) fine + 1000 else null)
    }
}
