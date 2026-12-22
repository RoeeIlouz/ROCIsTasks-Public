package com.rocisapps.tasks

import android.app.Application
import android.appwidget.AppWidgetManager
import android.content.ComponentCallbacks
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.concurrent.TimeUnit

/**
 * Runs in every process start (app, widget broadcasts, the Dart background worker).
 */
class RocisApplication : Application() {

    override fun onCreate() {
        super.onCreate()
        WidgetWorkGuard.ensure(this)
        WidgetThemeWatcher.start(this)
    }
}

/**
 * Keeps WorkManager from toggling its RescheduleReceiver on and off.
 *
 * Widget taps that need Dart (month paging, Today, filters, background task
 * completion) go through home_widget's WorkManager worker. WorkManager enables
 * `RescheduleReceiver` while it has unfinished work and disables it once none is
 * left. Each switch is a PACKAGE_CHANGED for this app, and the AppWidget service
 * answers that by resetting every one of the app's widgets to its initialLayout
 * (the XML placeholder: "September 2026", "October 2026") and re-sending
 * APPWIDGET_UPDATE to all of them, about a second after the tap.
 *
 * One never-due placeholder job keeps unfinished work in the queue, so the
 * receiver stays enabled and the package never changes. (Known WorkManager and
 * app widget interaction; this is the standard workaround.)
 */
object WidgetWorkGuard {
    private const val UNIQUE_NAME = "widget_reschedule_receiver_guard"

    fun ensure(context: Context) {
        try {
            val request = OneTimeWorkRequestBuilder<NoOpWorker>()
                .setInitialDelay(3650, TimeUnit.DAYS)
                .build()
            WorkManager.getInstance(context)
                .enqueueUniqueWork(UNIQUE_NAME, ExistingWorkPolicy.KEEP, request)
        } catch (e: Exception) {
            android.util.Log.w("WidgetWorkGuard", "Could not enqueue guard work", e)
        }
    }

    class NoOpWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
        override fun doWork(): Result = Result.success()
    }
}

/**
 * Redraws every widget when the system switches between light and dark, so
 * widgets on the "System Default" theme follow it without the app being opened.
 *
 * Manifest receivers never get ACTION_CONFIGURATION_CHANGED, so this listens in
 * the process. It also compares the last drawn mode on each process start, which
 * catches a switch made while the process was not running.
 */
object WidgetThemeWatcher {
    private const val PREF_LAST_NIGHT = "widget_last_night_mode"
    @Volatile private var started = false

    fun start(context: Context) {
        if (started) return
        started = true
        val app = context.applicationContext
        refreshIfChanged(app, app.resources.configuration)
        app.registerComponentCallbacks(object : ComponentCallbacks {
            override fun onConfigurationChanged(newConfig: Configuration) {
                refreshIfChanged(app, newConfig)
            }

            @Deprecated("Deprecated in Java")
            override fun onLowMemory() {}
        })
    }

    private fun refreshIfChanged(context: Context, config: Configuration) {
        try {
            val night = config.uiMode and Configuration.UI_MODE_NIGHT_MASK
            val prefs = HomeWidgetPlugin.getData(context)
            val last = prefs.getInt(PREF_LAST_NIGHT, -1)
            if (last == night) return
            prefs.edit().putInt(PREF_LAST_NIGHT, night).apply()
            // First run: widgets were just drawn with the current mode.
            if (last == -1) return
            val manager = AppWidgetManager.getInstance(context)
            for (provider in WidgetLimitHelper.ALL_PROVIDERS) {
                val component = ComponentName(context, provider)
                val ids = manager.getAppWidgetIds(component)
                if (ids.isEmpty()) continue
                context.sendBroadcast(Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE).apply {
                    this.component = component
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                })
            }
        } catch (e: Exception) {
            android.util.Log.w("WidgetThemeWatcher", "Could not refresh widgets", e)
        }
    }
}
