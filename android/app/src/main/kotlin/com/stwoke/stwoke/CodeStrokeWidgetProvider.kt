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
 * Uses a lightweight broadcast trampoline so [System.currentTimeMillis] is
 * stamped at the exact millisecond the clinician taps the widget, then opens
 * [MainActivity] directly into a new case's Clock tab with that Paged time.
 */
class CodeStrokeWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_WIDGET_CODE_STROKE_TAP =
            "com.stwoke.stwoke.ACTION_WIDGET_CODE_STROKE_TAP"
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

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_WIDGET_CODE_STROKE_TAP) {
            val exactTapEpochMs = System.currentTimeMillis()
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                action = MainActivity.ACTION_NEW_CODE_STROKE
                putExtra(MainActivity.EXTRA_PAGED_AT_EPOCH_MS, exactTapEpochMs)
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
                )
            }
            context.startActivity(launchIntent)
        }
    }

    private fun updateWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int
    ) {
        val views = RemoteViews(context.packageName, R.layout.code_stroke_widget)
        val tapIntent = Intent(context, CodeStrokeWidgetProvider::class.java).apply {
            action = ACTION_WIDGET_CODE_STROKE_TAP
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_CODE_TAP,
            tapIntent,
            flags
        )
        views.setOnClickPendingIntent(R.id.code_stroke_widget_root, pendingIntent)
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }
}
