package ir.sharif.mp.s401105797

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

internal class ReminderBridge(private val activity: Activity) {
    private var request: MethodChannel.Result? = null
    var destination: String? = null

    fun handle(call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            "syncReminders" -> {
                val list = call.argument<List<Map<String, Any?>>>("plan").orEmpty()
                val plan = JSONArray(list.map { JSONObject(it) })
                Reminders.replace(activity, plan, call.argument<String>("language") ?: "fa")
                result.success(null)
            }
            "requestAlerts" -> {
                if (Build.VERSION.SDK_INT < 33 || activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                    PackageManager.PERMISSION_GRANTED) {
                    result.success(activity.getSystemService(NotificationManager::class.java).areNotificationsEnabled())
                } else if (request == null) {
                    request = result
                    activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST)
                } else {
                    result.error("busy", "A notification request is already open.", null)
                }
            }
            "alertSettings" -> {
                activity.startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
                })
                result.success(null)
            }
            "reminderTarget" -> {
                result.success(destination)
                destination = null
            }
            else -> return false
        }
        return true
    }

    fun permissionResult(code: Int, grants: IntArray) {
        if (code != REQUEST) return
        request?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        request = null
    }

    companion object {
        private const val REQUEST = 690
        const val TARGET = "campuslife.reminder.target"
    }
}

internal object Reminders {
    private const val CHANNEL = "campuslife-reminders"
    private const val FIRE = "ir.sharif.mp.s401105797.REMINDER"

    private fun prefs(context: Context) = context.getSharedPreferences("reminders", Context.MODE_PRIVATE)
    private fun plan(context: Context) = JSONArray(prefs(context).getString("plan", "[]"))
    private fun entries(list: JSONArray) = (0 until list.length()).map { list.getJSONObject(it) }
    private fun alarm(context: Context) = context.getSystemService(AlarmManager::class.java)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    private fun operation(context: Context, key: String, tip: Int): PendingIntent? {
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = FIRE
            data = Uri.Builder().scheme("campuslife").authority("reminder").appendPath(key).build()
        }
        return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE or tip)
    }

    fun replace(context: Context, next: JSONArray, language: String) {
        val previous = entries(plan(context)).associateBy { it.getString("key") }
        val upcoming = entries(next).associateBy { it.getString("key") }
        prefs(context).edit().putString("plan", next.toString()).putString("language", language).commit()
        for ((key, entry) in previous) {
            val candidate = upcoming[key]
            if (candidate == null || candidate.getLong("at") != entry.getLong("at")) {
                operation(context, key, PendingIntent.FLAG_NO_CREATE)?.let { alarm(context).cancel(it) }
                manager(context).cancel(key, 0)
            }
        }
        for ((key, entry) in upcoming) {
            if (previous[key]?.optLong("at") != entry.getLong("at")) schedule(context, entry)
        }
    }

    fun restart(context: Context) {
        entries(plan(context)).forEach { schedule(context, it) }
    }

    private fun schedule(context: Context, entry: JSONObject) {
        val time = entry.getLong("at")
        if (time <= System.currentTimeMillis()) return
        val pending = operation(context, entry.getString("key"), PendingIntent.FLAG_UPDATE_CURRENT) ?: return
        alarm(context).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, pending)
    }

    @Suppress("DEPRECATION")
    fun deliver(context: Context, key: String) {
        val entry = entries(plan(context)).firstOrNull { it.optString("key") == key } ?: return
        if (entry.getLong("at") > System.currentTimeMillis()) return
        val service = manager(context)
        if (!service.areNotificationsEnabled()) return

        val title = if (prefs(context).getString("language", "fa") == "fa") "یادآورهای کمپس‌لایف" else "CampusLife reminders"
        val notification = if (Build.VERSION.SDK_INT >= 26) {
            service.createNotificationChannel(NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_DEFAULT))
            Notification.Builder(context, CHANNEL)
        } else {
            Notification.Builder(context).setDefaults(Notification.DEFAULT_ALL)
        }
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            data = Uri.Builder().scheme("campuslife").authority("open").appendPath(key).build()
            putExtra(ReminderBridge.TARGET, entry.getString("target"))
        }
        val tap = PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        notification
            .setContentTitle(entry.getString("label"))
            .setContentText(entry.getString("description"))
            .setSmallIcon(R.drawable.ic_campus_alert)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .setContentIntent(tap)
        service.notify(key, 0, notification.build())
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> Reminders.restart(context)
            else -> intent.data?.lastPathSegment?.let { Reminders.deliver(context, it) }
        }
    }
}
