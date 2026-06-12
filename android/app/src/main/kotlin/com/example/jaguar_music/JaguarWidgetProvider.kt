package com.example.jaguar_music

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.Intent
import android.widget.RemoteViews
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

            val prevIntent = Intent(context, JaguarWidgetProvider::class.java)
            prevIntent.action = "es.antonborri.home_widget.CLICK"
            prevIntent.data = android.net.Uri.parse("home_widget://prev")
            views.setOnClickPendingIntent(R.id.widget_prev, android.app.PendingIntent.getBroadcast(
                context, 0, prevIntent, android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
            ))

            val playIntent = Intent(context, JaguarWidgetProvider::class.java)
            playIntent.action = "es.antonborri.home_widget.CLICK"
            playIntent.data = android.net.Uri.parse("home_widget://play_pause")
            views.setOnClickPendingIntent(R.id.widget_play_pause, android.app.PendingIntent.getBroadcast(
                context, 1, playIntent, android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
            ))

            val nextIntent = Intent(context, JaguarWidgetProvider::class.java)
            nextIntent.action = "es.antonborri.home_widget.CLICK"
            nextIntent.data = android.net.Uri.parse("home_widget://next")
            views.setOnClickPendingIntent(R.id.widget_next, android.app.PendingIntent.getBroadcast(
                context, 2, nextIntent, android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
            ))

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
