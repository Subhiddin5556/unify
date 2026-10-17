package com.application.unify.widget

import android.content.Context
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject

/** One line of the widget. */
data class UnifyWidgetEntry(
    val subject: String,
    val detail: String,
    /** NOW, NEXT or TOMORROW. Empty for the rest. */
    val label: String,
    /** Amber rather than blue. */
    val isNow: Boolean,
)

/** Everything the widget draws. */
data class UnifyWidgetData(
    val entries: List<UnifyWidgetEntry>,
    val emptyMessage: String,
) {
    companion object {
        /** The key Dart writes under. */
        const val KEY = "unify_widget"

        /**
         * Reads what Dart last published.
         *
         * Nothing is computed here. The app works out which lesson is now and
         * which is next using the same `resolveDay` the screens use, and hands
         * the result over already worded — so the widget cannot disagree with
         * the app, and cannot show a class that was cancelled.
         */
        fun read(context: Context): UnifyWidgetData {
            val raw = HomeWidgetPlugin.getData(context).getString(KEY, null)
                ?: return UnifyWidgetData(emptyList(), "")

            return try {
                val json = JSONObject(raw)
                val array: JSONArray = json.optJSONArray("entries") ?: JSONArray()
                val entries = (0 until array.length()).map { index ->
                    val item = array.getJSONObject(index)
                    UnifyWidgetEntry(
                        subject = item.optString("subject"),
                        detail = item.optString("detail"),
                        label = item.optString("label"),
                        isNow = item.optBoolean("isNow"),
                    )
                }
                UnifyWidgetData(entries, json.optString("empty"))
            } catch (error: Exception) {
                // A half-written payload should show an empty widget, not crash
                // the launcher.
                UnifyWidgetData(emptyList(), "")
            }
        }
    }
}
