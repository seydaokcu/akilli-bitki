package com.example.akilli_bitki_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Ana ekran widget'ı (Tasarım5): Leafy, bugün su bekleyen bitkiler ve haftanın takvim yüzleri.
 * Veriyi uygulama (home_widget) yazar; "hafta" = "Pzt|12|gulen|0;Sal|13|bos|0;…" (son alan 1 ise bugün).
 */
class PlantWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val bekleyen = widgetData.getString("bekleyen", "0") != "0"
        val hafta = widgetData.getString("hafta", "")!!.split(';').filter { it.isNotBlank() }.map { it.split('|') }
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.plant_widget).apply {
                setTextViewText(R.id.widget_title, widgetData.getString("baslik", "Akıllı Bitki"))
                setTextViewText(R.id.widget_line1, widgetData.getString("satir1", "Uygulamayı açınca güncellenir"))
                setTextColor(R.id.widget_line1, if (bekleyen) Color.parseColor("#C2561A") else Color.parseColor("#2F6B2A"))
                setTextViewText(R.id.widget_line2, widgetData.getString("satir2", ""))
                for (i in 0 until 7) {
                    val g = hafta.getOrNull(i)
                    val ad = context.resources.getIdentifier("gun_ad$i", "id", context.packageName)
                    val yuz = context.resources.getIdentifier("gun_yuz$i", "id", context.packageName)
                    val no = context.resources.getIdentifier("gun_no$i", "id", context.packageName)
                    setTextViewText(ad, g?.getOrNull(0) ?: "")
                    setTextViewText(no, g?.getOrNull(1) ?: "")
                    val resim = g?.getOrNull(2)?.let { context.resources.getIdentifier("yuz_$it", "drawable", context.packageName) } ?: 0
                    setImageViewResource(yuz, if (resim != 0) resim else R.drawable.widget_bos_gun)
                    val bugun = g?.getOrNull(3) == "1"
                    setInt(no, "setBackgroundResource", if (bugun) R.drawable.widget_bugun else 0)
                    setTextColor(no, if (bugun) Color.WHITE else Color.parseColor("#2B3B55"))
                }
                setOnClickPendingIntent(R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
