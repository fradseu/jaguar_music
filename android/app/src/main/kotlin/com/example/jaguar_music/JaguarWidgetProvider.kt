package com.example.jaguar_music

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetProvider

class JaguarWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.home_widget_layout)

            val title = widgetData.getString("widget_song_title", "Nenhuma música")
            val artist = widgetData.getString("widget_artist", "")
            val isPlaying = widgetData.getBoolean("widget_is_playing", false)

            views.setTextViewText(R.id.widget_song_title, title)
            views.setTextViewText(R.id.widget_artist, artist)

            val playIcon = if (isPlaying) R.drawable.ic_pause else R.drawable.ic_play
            views.setImageViewResource(R.id.widget_play_pause, playIcon)

            // Os cliques vão para o HomeWidgetBackgroundReceiver, que executa o
            // callback Dart registrado (jaguarWidgetCallback).
            views.setOnClickPendingIntent(
                R.id.widget_prev,
                HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("home_widget://prev"))
            )
            views.setOnClickPendingIntent(
                R.id.widget_play_pause,
                HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("home_widget://play_pause"))
            )
            views.setOnClickPendingIntent(
                R.id.widget_next,
                HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("home_widget://next"))
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
