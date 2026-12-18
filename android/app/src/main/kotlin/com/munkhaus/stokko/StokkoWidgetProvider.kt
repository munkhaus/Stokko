package com.munkhaus.stokko

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors
import javax.net.ssl.HttpsURLConnection
import kotlin.math.roundToLong

/**
 * Native Android Home Screen Widget for Stokko.
 *
 * Keeps portfolio wealth, daily movement, and top Buy advice online in the
 * background every 15 minutes (Android's battery-friendly inexact alarm
 * cadence) + instant 1-tap refresh — even when the Flutter app is closed.
 */
class StokkoWidgetProvider : AppWidgetProvider() {

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        schedulePeriodicRefresh(context)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        cancelPeriodicRefresh(context)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        schedulePeriodicRefresh(context)
        renderAllWidgets(context, appWidgetManager, appWidgetIds)
        triggerLiveBackgroundFetch(context, appWidgetManager, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH_LIVE) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, StokkoWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                triggerLiveBackgroundFetch(context, manager, ids)
            }
        }
    }

    private fun triggerLiveBackgroundFetch(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val pendingResult = goAsync()
        executor.execute {
            try {
                refreshLiveQuotesIntoPrefs(context)
                renderAllWidgets(context, appWidgetManager, appWidgetIds)
            } catch (_: Exception) {
                // Keep last valid snapshot on offline/network error.
            } finally {
                pendingResult.finish()
            }
        }
    }

    companion object {
        const val PREFS_NAME = "stokko_widget_prefs"
        const val ACTION_REFRESH_LIVE = "com.munkhaus.stokko.ACTION_REFRESH_LIVE"
        private const val REFRESH_INTERVAL_MS = 15L * 60L * 1000L // 15 min
        private val executor = Executors.newSingleThreadExecutor()

        fun schedulePeriodicRefresh(context: Context) {
            val alarmManager =
                context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val pi = refreshPendingIntent(context)
            alarmManager.setInexactRepeating(
                AlarmManager.ELAPSED_REALTIME,
                SystemClock.elapsedRealtime() + REFRESH_INTERVAL_MS,
                REFRESH_INTERVAL_MS,
                pi
            )
        }

        fun cancelPeriodicRefresh(context: Context) {
            val alarmManager =
                context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            alarmManager.cancel(refreshPendingIntent(context))
        }

        private fun refreshPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, StokkoWidgetProvider::class.java).apply {
                action = ACTION_REFRESH_LIVE
            }
            return PendingIntent.getBroadcast(
                context,
                1001,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun renderAllWidgets(
            context: Context,
            appWidgetManager: AppWidgetManager = AppWidgetManager.getInstance(context),
            appWidgetIds: IntArray? = null
        ) {
            val ids = appWidgetIds ?: appWidgetManager.getAppWidgetIds(
                ComponentName(context, StokkoWidgetProvider::class.java)
            )
            if (ids.isEmpty()) return

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val wealthText = prefs.getString("totalWealthFormatted", "100.000,00 kr.") ?: "100.000,00 kr."
            val returnLine = prefs.getString("returnLine", "Afkast: +0,00% · I dag: +0,00%")
                ?: "Afkast: +0,00% · I dag: +0,00%"
            val directionLabel = prefs.getString("directionLabel", "● Live") ?: "● Live"
            val direction = prefs.getString("direction", "flat") ?: "flat"
            val topAdvice = prefs.getString("topAdvice", "Åbn Stokko for live signaler")
                ?: "Åbn Stokko for live signaler"
            val updatedAt = prefs.getString("updatedAt", "Live") ?: "Live"

            val dirColor = when (direction) {
                "up" -> Color.parseColor("#0E6F52")
                "down" -> Color.parseColor("#B83227")
                else -> Color.parseColor("#0F766E")
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val launchPi = PendingIntent.getActivity(
                context,
                1002,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val refreshPi = refreshPendingIntent(context)

            for (widgetId in ids) {
                val views = RemoteViews(context.packageName, R.layout.stokko_home_widget)
                views.setTextViewText(R.id.widget_total_wealth, wealthText)
                views.setTextViewText(R.id.widget_return_line, returnLine)
                views.setTextViewText(R.id.widget_direction_pill, directionLabel)
                views.setTextColor(R.id.widget_direction_pill, dirColor)
                views.setTextViewText(R.id.widget_top_advice, topAdvice)
                views.setTextViewText(R.id.widget_updated_at, updatedAt)

                views.setOnClickPendingIntent(R.id.widget_root, launchPi)
                views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshPi)
                appWidgetManager.updateAppWidget(widgetId, views)
            }
        }

        /**
         * Fetches live FX (Frankfurter ECB) and live stock quotes (Yahoo Finance)
         * for every held position directly in native Kotlin so the widget stays
         * online even while the Flutter app is closed.
         */
        private fun refreshLiveQuotesIntoPrefs(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val holdingsRaw = prefs.getString("holdingsJson", "[]") ?: "[]"
            val holdings = JSONArray(holdingsRaw)
            val baseCurrency = prefs.getString("baseCurrency", "DKK") ?: "DKK"
            val startingMinor = prefs.getLong("startingCapitalMinor", 10000000L)
            val cashMinor = prefs.getLong("cashMinor", startingMinor)

            if (holdings.length() == 0) {
                val stamp = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date())
                prefs.edit().putString("updatedAt", "Kl. $stamp").apply()
                return
            }

            val fxFromUsd = fetchFxFromUsd()
            var holdingsValMinor = 0L
            var todayDeltaMinor = 0L

            for (i in 0 until holdings.length()) {
                val item = holdings.getJSONObject(i)
                val symbol = item.getString("symbol")
                val shares = item.getDouble("shares")
                val fallbackCostMinor = item.optLong("totalCostBaseMinor", 0L)
                val quote = fetchYahooLiveQuote(symbol)
                if (quote == null) {
                    holdingsValMinor += fallbackCostMinor
                    continue
                }
                val liveBaseMinor = convertMinor(
                    quote.priceMinor,
                    quote.currency,
                    baseCurrency,
                    fxFromUsd
                )
                val prevBaseMinor = convertMinor(
                    quote.prevCloseMinor,
                    quote.currency,
                    baseCurrency,
                    fxFromUsd
                )
                holdingsValMinor += (liveBaseMinor * shares).roundToLong()
                todayDeltaMinor += ((liveBaseMinor - prevBaseMinor) * shares).roundToLong()
            }

            val totalWealthMinor = cashMinor + holdingsValMinor
            val totalReturnMinor = totalWealthMinor - startingMinor
            val totalReturnPct = if (startingMinor > 0L) {
                (totalReturnMinor.toDouble() / startingMinor.toDouble()) * 100.0
            } else 0.0
            val yesterdayWealth = totalWealthMinor - todayDeltaMinor
            val todayPct = if (yesterdayWealth > 0L) {
                (todayDeltaMinor.toDouble() / yesterdayWealth.toDouble()) * 100.0
            } else 0.0

            val trendSignal = if (totalReturnMinor != 0L) totalReturnMinor else todayDeltaMinor
            val direction = when {
                trendSignal > 0L -> "up"
                trendSignal < 0L -> "down"
                else -> "flat"
            }
            val directionLabel = when (direction) {
                "up" -> "↗ På vej op · Live"
                "down" -> "↘ På vej ned · Live"
                else -> "● Stabil · Live"
            }

            val signTotal = if (totalReturnPct >= 0) "+" else ""
            val signToday = if (todayPct >= 0) "+" else ""
            val returnLine = String.format(
                Locale.US,
                "Afkast: %s%.2f%% · I dag: %s%.2f%%",
                signTotal,
                totalReturnPct,
                signToday,
                todayPct
            )
            val wealthText = formatMoney(totalWealthMinor, baseCurrency)
            val stamp = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date())

            prefs.edit()
                .putString("totalWealthFormatted", wealthText)
                .putString("returnLine", returnLine)
                .putString("direction", direction)
                .putString("directionLabel", directionLabel)
                .putString("updatedAt", "Kl. $stamp")
                .apply()
        }

        private data class SimpleQuote(
            val priceMinor: Long,
            val prevCloseMinor: Long,
            val currency: String
        )

        private fun fetchFxFromUsd(): Map<String, Double> {
            val fallback = mutableMapOf(
                "USD" to 1.0,
                "DKK" to 6.95,
                "EUR" to 0.93,
                "GBP" to 0.79,
                "SEK" to 10.65,
                "NOK" to 10.85
            )
            return try {
                val url = URL("https://api.frankfurter.app/latest?from=USD&to=DKK,EUR,GBP,SEK,NOK")
                val conn = (url.openConnection() as HttpsURLConnection).apply {
                    connectTimeout = 5000
                    readTimeout = 5000
                    setRequestProperty("User-Agent", "StokkoWidget/1.0")
                }
                if (conn.responseCode == 200) {
                    val body = conn.inputStream.bufferedReader().use { it.readText() }
                    val rates = JSONObject(body).optJSONObject("rates")
                    if (rates != null) {
                        for (k in listOf("DKK", "EUR", "GBP", "SEK", "NOK")) {
                            val v = rates.optDouble(k, -1.0)
                            if (v > 0.0) fallback[k] = v
                        }
                    }
                }
                conn.disconnect()
                fallback
            } catch (_: Exception) {
                fallback
            }
        }

        private fun fetchYahooLiveQuote(symbol: String): SimpleQuote? {
            return try {
                val url = URL(
                    "https://query1.finance.yahoo.com/v8/finance/chart/$symbol?interval=1d&range=5d"
                )
                val conn = (url.openConnection() as HttpsURLConnection).apply {
                    connectTimeout = 5000
                    readTimeout = 5000
                    setRequestProperty(
                        "User-Agent",
                        "Mozilla/5.0 (compatible; Stokko/1.0; +https://stokko.app)"
                    )
                }
                if (conn.responseCode != 200) {
                    conn.disconnect()
                    return null
                }
                val body = conn.inputStream.bufferedReader().use { it.readText() }
                conn.disconnect()
                val result = JSONObject(body)
                    .getJSONObject("chart")
                    .getJSONArray("result")
                    .getJSONObject(0)
                val meta = result.getJSONObject("meta")
                val rawCurrency = meta.optString("currency", "USD")
                val isPence = rawCurrency == "GBp"
                val scale = if (isPence) 0.01 else 1.0
                val normCurrency = if (isPence) "GBP" else rawCurrency.uppercase(Locale.US)
                val price = meta.optDouble("regularMarketPrice", -1.0)
                if (price <= 0.0) return null
                // Prefer `previousClose` or the prior daily candle close; `chartPreviousClose`
                // on `range=5d` is 5 trading days old, not yesterday's close.
                var prev = meta.optDouble("previousClose", -1.0)
                if (prev <= 0.0) {
                    val closes = result.optJSONObject("indicators")
                        ?.optJSONArray("quote")
                        ?.optJSONObject(0)
                        ?.optJSONArray("close")
                    if (closes != null && closes.length() >= 2) {
                        val validCloses = mutableListOf<Double>()
                        for (i in 0 until closes.length()) {
                            if (!closes.isNull(i)) {
                                val c = closes.optDouble(i, -1.0)
                                if (c > 0.0) validCloses.add(c)
                            }
                        }
                        if (validCloses.size >= 2) {
                            prev = validCloses[validCloses.size - 2]
                        }
                    }
                }
                if (prev <= 0.0) {
                    prev = meta.optDouble("chartPreviousClose", price)
                }
                SimpleQuote(
                    priceMinor = (price * scale * 100.0).roundToLong(),
                    prevCloseMinor = (prev * scale * 100.0).roundToLong(),
                    currency = normCurrency
                )
            } catch (_: Exception) {
                null
            }
        }

        private fun convertMinor(
            amountMinor: Long,
            fromIso: String,
            toIso: String,
            fxFromUsd: Map<String, Double>
        ): Long {
            if (fromIso == toIso) return amountMinor
            val fromRate = fxFromUsd[fromIso] ?: 1.0
            val toRate = fxFromUsd[toIso] ?: 1.0
            if (fromRate <= 0.0) return amountMinor
            return ((amountMinor.toDouble() / fromRate) * toRate).roundToLong()
        }

        private fun formatMoney(minor: Long, iso: String): String {
            val major = minor / 100.0
            return when (iso) {
                "DKK" -> String.format(Locale.GERMANY, "%,.2f kr.", major)
                "EUR" -> String.format(Locale.GERMANY, "€%,.2f", major)
                "GBP" -> String.format(Locale.UK, "£%,.2f", major)
                else -> String.format(Locale.US, "$%,.2f", major)
            }
        }
    }
}
