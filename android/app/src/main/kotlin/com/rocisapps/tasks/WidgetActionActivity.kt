package com.rocisapps.tasks

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

/**
 * Target of the widget list rows and checkboxes (a list takes one PendingIntent
 * template, so both go to the same activity). It has no window (Theme.NoDisplay)
 * and finishes in onCreate:
 *  - `rocistasks://complete?id=…` completes the task in place: in the running app
 *    when its engine is alive (it owns the task store), otherwise in the Dart
 *    background handler. Nothing is shown.
 *  - any other link opens [MainActivity] with it, as the template used to.
 */
class WidgetActionActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val data = intent?.data
        if (data != null && data.scheme == "rocistasks" && data.host == "complete") {
            complete(data)
        } else {
            openApp()
        }
        finish()
    }

    private fun complete(data: android.net.Uri) {
        val id = data.getQueryParameter("id").orEmpty()
        if (id.isEmpty()) return
        val link = data.toString()
        val channel = MainActivity.liveWidgetChannel
        when {
            channel != null -> channel.invokeMethod("onWidgetClick", link)
            // ROCIs Schedule assignments need the app's sign-in: open it as before.
            id.startsWith("sa:") -> openApp()
            else -> try {
                HomeWidgetBackgroundIntent.getBroadcast(applicationContext, data).send()
            } catch (_: Exception) {
                openApp()
            }
        }
    }

    private fun openApp() {
        startActivity(Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = intent?.data
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        })
    }
}
