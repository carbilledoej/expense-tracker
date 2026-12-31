package com.example.expense_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The home screen widget: spending of this month, the budget and a + button.
 *
 * It reads the app's own files, so it is right even when the app was not
 * opened, for example in a new month. It never writes to them.
 */
class ExpenseWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        try {
            val views = build(context)
            ids.forEach { manager.updateAppWidget(it, views) }
        } catch (error: Exception) {
            // Keeps what the widget already shows.
            Log.w("ExpenseWidget", "Update failed", error)
        }
    }

    companion object {
        const val ACTION_ADD = "com.example.expense_tracker.ADD_EXPENSE"

        // The same names as in database.dart and dashboard.dart.
        private const val DATABASE = "expense_tracker.db"
        private const val BUDGET_FILE = "monthly_budget.txt"

        /** Updates every widget on the home screen. */
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(
                ComponentName(context, ExpenseWidget::class.java),
            )
            if (ids.isNotEmpty()) ExpenseWidget().onUpdate(context, manager, ids)
        }

        private fun build(context: Context): RemoteViews {
            val now = Date()
            val database = context.getDatabasePath(DATABASE)
            val spent = spentIn(database, SimpleDateFormat("yyyy-MM", Locale.US).format(now))
            val budget = readBudget(File(database.parentFile, BUDGET_FILE))
            val over = budget != null && spent > budget

            val detail = when {
                budget == null -> "No budget set"
                over -> "${peso(spent - budget)} over your ${peso(budget)} budget"
                else -> "${peso(budget - spent)} left of ${peso(budget)}"
            }

            return RemoteViews(context.packageName, R.layout.expense_widget).apply {
                val month = SimpleDateFormat("MMMM", Locale.US).format(now)
                setTextViewText(R.id.widget_label, "Spent in $month")
                setTextViewText(R.id.widget_total, peso(spent))
                setTextViewText(R.id.widget_detail, detail)

                // Two bars, because older Android cannot recolor one.
                val percent =
                    if (budget == null) 0 else (spent / budget * 100).toInt().coerceIn(0, 100)
                setProgressBar(R.id.widget_bar, 100, percent, false)
                setViewVisibility(
                    R.id.widget_bar,
                    if (budget != null && !over) View.VISIBLE else View.GONE,
                )
                if (over) {
                    // The budget as a part of the spending. The limits keep
                    // both colors wide enough to see.
                    val share = (budget!! / spent * 100).toInt().coerceIn(8, 86)
                    setProgressBar(R.id.widget_bar_over, 100, share, false)
                    setInt(R.id.widget_bar_over, "setSecondaryProgress", share + 2)
                }
                setViewVisibility(
                    R.id.widget_bar_over,
                    if (over) View.VISIBLE else View.GONE,
                )

                setOnClickPendingIntent(android.R.id.background, openApp(context, null))
                setOnClickPendingIntent(R.id.widget_add, openApp(context, ACTION_ADD))
            }
        }

        /** The total of [month], such as 2026-12. */
        private fun spentIn(database: File, month: String): Double {
            // The app has not been opened yet.
            if (!database.exists()) return 0.0

            return SQLiteDatabase.openDatabase(
                database.path,
                null,
                SQLiteDatabase.OPEN_READONLY,
            ).use { db ->
                db.rawQuery(
                    "SELECT SUM(amount) FROM expenses WHERE date LIKE ?",
                    arrayOf("$month-%"),
                ).use { if (it.moveToFirst()) it.getDouble(0) else 0.0 }
            }
        }

        private fun readBudget(file: File): Double? {
            if (!file.exists()) return null
            return file.readText().trim().toDoubleOrNull()?.takeIf { it > 0 }
        }

        private fun peso(amount: Double) = "₱" + String.format(Locale.US, "%,.2f", amount)

        private fun openApp(context: Context, action: String?): PendingIntent {
            val intent = Intent(context, MainActivity::class.java)
            if (action == null) {
                // The same intent as the app icon, so the app opens as it was.
                intent.action = Intent.ACTION_MAIN
                intent.addCategory(Intent.CATEGORY_LAUNCHER)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            } else {
                intent.action = action
                intent.addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
            }
            return PendingIntent.getActivity(
                context,
                if (action == null) 0 else 1,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
