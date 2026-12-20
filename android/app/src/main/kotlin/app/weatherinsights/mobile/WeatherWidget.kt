package app.weatherinsights.mobile

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetPlugin

class WeatherWidget : HomeWidgetProvider() {
    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle
    ) {
        onUpdate(context, manager, intArrayOf(id), HomeWidgetPlugin.getData(context))
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (id in appWidgetIds) {
            val width = appWidgetManager.getAppWidgetOptions(id)
                .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
            val large = width >= 250
            val layout = if (large) R.layout.weather_widget_medium else R.layout.weather_widget_small
            val views = RemoteViews(context.packageName, layout)
            fun display(view: Int, key: String, fallback: String = "—") {
                views.setTextViewText(view, widgetData.getString(key, fallback))
            }
            display(R.id.city_name, "city", "Weather Insights")
            display(R.id.temperature, "temperature")
            display(R.id.condition, "condition")
            if (large) {
                display(R.id.feels_like, "feelsLike")
                display(R.id.day0_date, "day0_date")
                display(R.id.day1_date, "day1_date")
                display(R.id.day2_date, "day2_date")
                display(R.id.day0_temp, "day0_temp")
                display(R.id.day1_temp, "day1_temp")
                display(R.id.day2_temp, "day2_temp")
            } else {
                display(R.id.update_time, "lastUpdate")
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
