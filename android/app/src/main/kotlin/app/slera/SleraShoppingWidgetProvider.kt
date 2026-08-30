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

class SleraShoppingWidgetProvider : AppWidgetProvider() {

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
        private const val TAG = "SleraShoppingWidget"

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            options: Bundle?
        ) {
            try {
                val widgetData = HomeWidgetPlugin.getData(context)
                val views = RemoteViews(context.packageName, R.layout.slera_shopping_widget)

                val count = widgetData.getInt("slera_shopping_count", 0)
                val item1 = widgetData.getString("slera_shopping_item_1", "") ?: ""
                val item2 = widgetData.getString("slera_shopping_item_2", "") ?: ""
                val item3 = widgetData.getString("slera_shopping_item_3", "") ?: ""
                val item4 = widgetData.getString("slera_shopping_item_4", "") ?: ""
                val item5 = widgetData.getString("slera_shopping_item_5", "") ?: ""
                val remaining = widgetData.getString("slera_shopping_remaining", "") ?: ""

                views.setTextViewText(R.id.widget_shopping_count_badge, "$count")

                // Determine height for adaptive density
                val minHeight = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) ?: 110
                val isCompact = minHeight < 90

                if (item1.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_shopping_item_1, item1)
                    views.setViewVisibility(R.id.widget_shopping_item_1, View.VISIBLE)
                } else {
                    views.setTextViewText(R.id.widget_shopping_item_1, "No items in shopping list")
                    views.setViewVisibility(R.id.widget_shopping_item_1, View.VISIBLE)
                }

                if (!isCompact && item2.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_shopping_item_2, item2)
                    views.setViewVisibility(R.id.widget_shopping_item_2, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_shopping_item_2, View.GONE)
                }

                if (!isCompact && item3.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_shopping_item_3, item3)
                    views.setViewVisibility(R.id.widget_shopping_item_3, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_shopping_item_3, View.GONE)
                }

                if (!isCompact && item4.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_shopping_item_4, item4)
                    views.setViewVisibility(R.id.widget_shopping_item_4, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_shopping_item_4, View.GONE)
                }

                if (!isCompact && item5.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_shopping_item_5, item5)
                    views.setViewVisibility(R.id.widget_shopping_item_5, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_shopping_item_5, View.GONE)
                }

                views.setTextViewText(R.id.widget_shopping_remaining_label, remaining)

                // Setup deep link pending intent
                val openShoppingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://shopping")
                )
                views.setOnClickPendingIntent(R.id.widget_shopping_root, openShoppingIntent)
                views.setOnClickPendingIntent(R.id.widget_shopping_add_btn, openShoppingIntent)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (t: Throwable) {
                Log.e(TAG, "Error updating Slera Shopping Widget", t)
                try {
                    val fallbackViews = RemoteViews(context.packageName, R.layout.slera_shopping_widget)
                    appWidgetManager.updateAppWidget(appWidgetId, fallbackViews)
                } catch (fallbackError: Throwable) {
                    Log.e(TAG, "Failed to render fallback shopping widget", fallbackError)
                }
            }
        }
    }
}
