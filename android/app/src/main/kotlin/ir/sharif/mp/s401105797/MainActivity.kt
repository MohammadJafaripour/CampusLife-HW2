package ir.sharif.mp.s401105797

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.sharif.mp.s401105797/campuslife")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "dataPath" -> result.success(File(filesDir, "campuslife.json").absolutePath)
                    else -> result.notImplemented()
                }
            }
    }
}
