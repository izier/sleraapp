package app.slera

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin

class SleraPantryWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            updateAppWidget(context, appWidgetManager, appWidgetId, options)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateAppWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    companion object {
        private const val TAG = "SleraPantryWidget"

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            options: Bundle?
        ) {
            try {
                val widgetData = HomeWidgetPlugin.getData(context)
                val views = RemoteViews(context.packageName, R.layout.slera_pantry_widget)

                val inStock = widgetData.getInt("slera_pantry_in_stock_count", 0)
                val expCount = widgetData.getInt("slera_pantry_expiring_count", 0)
                val exp1 = widgetData.getString("slera_pantry_expiring_1", "") ?: ""
                val exp2 = widgetData.getString("slera_pantry_expiring_2", "") ?: ""
                val exp3 = widgetData.getString("slera_pantry_expiring_3", "") ?: ""
                val summary = widgetData.getString("slera_pantry_expiring_summary", "") ?: ""

                views.setTextViewText(R.id.widget_pantry_stock_badge, "$inStock in stock")

                val minHeight = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) ?: 110
                val isCompact = minHeight < 90

                if (exp1.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_pantry_expiring_1, exp1)
                    views.setViewVisibility(R.id.widget_pantry_expiring_1, View.VISIBLE)
                } else {
                    views.setTextViewText(R.id.widget_pantry_expiring_1, "All pantry items fresh ✓")
                    views.setViewVisibility(R.id.widget_pantry_expiring_1, View.VISIBLE)
                }

                if (!isCompact && exp2.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_pantry_expiring_2, exp2)
                    views.setViewVisibility(R.id.widget_pantry_expiring_2, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_pantry_expiring_2, View.GONE)
                }

                if (!isCompact && exp3.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_pantry_expiring_3, exp3)
                    views.setViewVisibility(R.id.widget_pantry_expiring_3, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_pantry_expiring_3, View.GONE)
                }

                views.setTextViewText(R.id.widget_pantry_summary_label, summary)

                // Deep Links
                val openPantryIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://pantry")
                )
                val openChefIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://pantry_chef")
                )

                views.setOnClickPendingIntent(R.id.widget_pantry_root, openPantryIntent)
                views.setOnClickPendingIntent(R.id.widget_pantry_cook_btn, openChefIntent)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (t: Throwable) {
                Log.e(TAG, "Error updating Slera Pantry Widget", t)
                try {
                    val fallbackViews = RemoteViews(context.packageName, R.layout.slera_pantry_widget)
                    appWidgetManager.updateAppWidget(appWidgetId, fallbackViews)
                } catch (fallbackError: Throwable) {
                    Log.e(TAG, "Failed to render fallback widget", fallbackError)
                }
            }
        }
    }
}
