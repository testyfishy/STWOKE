package com.stwoke.stwoke

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

/**
 * 1-tap high-contrast crimson CODE STROKE home screen widget.
 *
 * Uses a direct [PendingIntent.getActivity] targeting [MainActivity] (required
 * on Android 12+/14+ where BroadcastReceiver Background Activity Launch
 * trampolines are blocked). [MainActivity] stamps [System.currentTimeMillis]
 * immediately upon launch before Flutter engine initialization.
 */
class CodeStrokeWidgetProvider : AppWidgetProvider() {
    companion object {
        private const val REQUEST_CODE_TAP = 4091
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    private fun updateWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int
    ) {
        val views = RemoteViews(context.packageName, R.layout.code_stroke_widget)
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = MainActivity.ACTION_NEW_CODE_STROKE
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
        val pendingIntent = PendingIntent.getActivity(
            context,
            REQUEST_CODE_TAP,
            launchIntent,
            flags
        )
        views.setOnClickPendingIntent(R.id.code_stroke_widget_root, pendingIntent)
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }
}
