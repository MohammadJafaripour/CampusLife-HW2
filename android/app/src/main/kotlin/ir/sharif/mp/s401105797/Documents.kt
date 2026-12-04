package ir.sharif.mp.s401105797

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

internal class Documents(private val activity: Activity) {
    private var pending: Request? = null

    private data class Request(
        val mode: String,
        val result: MethodChannel.Result,
        val text: String? = null
    )

    @Suppress("DEPRECATION")
    fun handle(call: MethodCall, result: MethodChannel.Result): Boolean {
        val mode = call.method
        val intent = when (mode) {
            "saveBackup" -> Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                type = "application/json"
                putExtra(Intent.EXTRA_TITLE, "CampusLife-backup.json")
            }
            "readBackup" -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = "*/*"
            }
            "pickImage" -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = "image/*"
            }
            else -> return false
        }
        if (pending != null) {
            result.error("busy", "A document picker is already open.", null)
            return true
        }
        intent.addCategory(Intent.CATEGORY_OPENABLE)
        try {
            pending = Request(mode, result, call.argument<String>("text"))
            activity.startActivityForResult(intent, PICKER_CODE)
        } catch (exception: Exception) {
            pending = null
            result.error("picker", exception.message, null)
        }
        return true
    }

    fun complete(requestCode: Int, resultCode: Int, uri: Uri?): Boolean {
        if (requestCode != PICKER_CODE) return false
        val request = pending ?: return true
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending = null
            request.result.success(null)
            return true
        }
        Thread({
            val outcome = runCatching {
                when (request.mode) {
                    "saveBackup" -> {
                        val stream = checkNotNull(activity.contentResolver.openOutputStream(uri, "wt"))
                        stream.use { it.write(checkNotNull(request.text).toByteArray(Charsets.UTF_8)) }
                        true
                    }
                    "readBackup" -> read(uri, 24 * 1024 * 1024).toString(Charsets.UTF_8)
                    else -> read(uri, 2 * 1024 * 1024)
                }
            }
            activity.runOnUiThread {
                pending = null
                outcome.fold(request.result::success) {
                    request.result.error("file", it.message, null)
                }
            }
        }, "CampusLife documents").start()
        return true
    }

    private fun read(uri: Uri, limit: Int): ByteArray {
        val input = checkNotNull(activity.contentResolver.openInputStream(uri))
        return input.use { stream ->
            val output = ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) {
                val read = stream.read(buffer)
                if (read < 0) break
                require(output.size() + read <= limit) { "The selected file is too large." }
                output.write(buffer, 0, read)
            }
            output.toByteArray()
        }
    }

    private companion object {
        const val PICKER_CODE = 689
    }
}
