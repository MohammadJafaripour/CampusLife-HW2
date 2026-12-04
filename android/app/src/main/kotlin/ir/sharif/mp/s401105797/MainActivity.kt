package ir.sharif.mp.s401105797

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val documents = Documents(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.sharif.mp.s401105797/campuslife")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "dataPath" -> result.success(File(filesDir, "campuslife.json").absolutePath)
                    else -> if (!documents.handle(call, result)) result.notImplemented() else Unit
                }
            }
    }

    @Deprecated("The host Activity forwards the Storage Access Framework result here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!documents.complete(requestCode, resultCode, data?.data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
