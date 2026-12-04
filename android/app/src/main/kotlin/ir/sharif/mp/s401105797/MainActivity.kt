package ir.sharif.mp.s401105797

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val documents = Documents(this)
    private val reminders = ReminderBridge(this)
    private val campusLock = CampusLock(this)
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        reminders.destination = intent.getStringExtra(ReminderBridge.TARGET)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.sharif.mp.s401105797/campuslife")
        channel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "dataPath" -> result.success(File(filesDir, "campuslife.json").absolutePath)
                    else -> if (!documents.handle(call, result) && !reminders.handle(call, result) && !campusLock.handle(call, result)) {
                        result.notImplemented()
                    } else Unit
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        reminders.destination = intent.getStringExtra(ReminderBridge.TARGET)
        if (reminders.destination != null) channel?.invokeMethod("reminderTapped", null)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, results)
        reminders.permissionResult(requestCode, results)
    }

    @Deprecated("The host Activity forwards the Storage Access Framework result here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!documents.complete(requestCode, resultCode, data?.data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
