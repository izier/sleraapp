package app.slera

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin

class SleraMealPlanWidgetProvider : AppWidgetProvider() {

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
        private const val TAG = "SleraMealPlanWidget"

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            options: Bundle?
        ) {
            try {
                val widgetData = HomeWidgetPlugin.getData(context)
                val views = RemoteViews(context.packageName, R.layout.slera_meal_plan_widget)

                val lunch = widgetData.getString("slera_meal_plan_lunch", "No lunch planned") ?: "No lunch planned"
                val dinner = widgetData.getString("slera_meal_plan_dinner", "No dinner planned") ?: "No dinner planned"
                val lunchId = widgetData.getString("slera_meal_plan_lunch_id", "") ?: ""
                val dinnerId = widgetData.getString("slera_meal_plan_dinner_id", "") ?: ""
                val status = widgetData.getString("slera_meal_plan_status", "Today's Cooking Ready") ?: "Today's Cooking Ready"

                views.setTextViewText(R.id.widget_meal_lunch_text, lunch)
                views.setTextViewText(R.id.widget_meal_dinner_text, dinner)
                views.setTextViewText(R.id.widget_meal_plan_status, status)

                // Deep Links
                val openMealPlanIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("slera://meal_plan")
                )

                val primaryRecipeId = if (dinnerId.isNotEmpty()) dinnerId else lunchId
                val startCookUri = if (primaryRecipeId.isNotEmpty()) "slera://cook?recipeId=$primaryRecipeId" else "slera://meal_plan"

                val openCookIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse(startCookUri)
                )

                views.setOnClickPendingIntent(R.id.widget_meal_plan_root, openMealPlanIntent)
                views.setOnClickPendingIntent(R.id.widget_meal_start_cook_btn, openCookIntent)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (t: Throwable) {
                Log.e(TAG, "Error updating Slera Meal Plan Widget", t)
                try {
                    val fallbackViews = RemoteViews(context.packageName, R.layout.slera_meal_plan_widget)
                    appWidgetManager.updateAppWidget(appWidgetId, fallbackViews)
                } catch (fallbackError: Throwable) {
                    Log.e(TAG, "Failed to render fallback meal plan widget", fallbackError)
                }
            }
        }
    }
}
