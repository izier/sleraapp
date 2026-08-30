package app.slera

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent

class SleraQuickActionsWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateAppWidget(context, appWidgetManager, appWidgetId)
    }

    companion object {
        private const val TAG = "SleraQuickActionsWidget"

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            try {
                val views = RemoteViews(context.packageName, R.layout.slera_quick_actions_widget)

                // Deep Links for 4 fast actions
                val scanIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://scan")
                )
                val shoppingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://shopping")
                )
                val pantryIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://pantry")
                )
                val chefIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://pantry_chef")
                )

                views.setOnClickPendingIntent(R.id.widget_action_scan, scanIntent)
                views.setOnClickPendingIntent(R.id.widget_action_shopping, shoppingIntent)
                views.setOnClickPendingIntent(R.id.widget_action_pantry, pantryIntent)
                views.setOnClickPendingIntent(R.id.widget_action_chef, chefIntent)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (t: Throwable) {
                Log.e(TAG, "Error updating Slera Quick Actions Widget", t)
                try {
                    val fallbackViews = RemoteViews(context.packageName, R.layout.slera_quick_actions_widget)
                    appWidgetManager.updateAppWidget(appWidgetId, fallbackViews)
                } catch (fallbackError: Throwable) {
                    Log.e(TAG, "Failed to render fallback quick actions widget", fallbackError)
                }
            }
        }
    }
}
