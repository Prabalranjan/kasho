package com.kashoapp.kasho

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.view.WindowManager
import androidx.activity.result.ActivityResult
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import androidx.fragment.app.FragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Backup, restore and CSV export files, and FLAG_SECURE for the app lock
 * (phase-1e WP 1e-02, ADR-0014). Behind lib/platform/document_bridge.dart.
 *
 * Files go through Android's own picker (ACTION_CREATE_DOCUMENT /
 * ACTION_OPEN_DOCUMENT): no storage permission, and the bytes go only to
 * the place the user picked. File contents are never logged.
 *
 * Create it while the activity is being constructed: the result launcher
 * must be registered before the activity starts.
 */
class DocumentChannel(private val activity: FragmentActivity) : MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())

    /** What to do with the picked document, while the picker is open. */
    private var onPicked: ((Uri?) -> Unit)? = null

    /** The Dart call waiting on the open picker, so a destroyed activity can fail it. */
    private var pending: MethodChannel.Result? = null

    private val launcher: ActivityResultLauncher<Intent> =
        activity.registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
            result: ActivityResult ->
            val uri = if (result.resultCode == Activity.RESULT_OK) result.data?.data else null
            val then = onPicked
            onPicked = null
            pending = null
            then?.invoke(uri)
        }

    /**
     * The activity is going away (rotation, process pressure) with a picker
     * open: its answer would never reach Dart, so fail the call and let the
     * user try again.
     */
    fun onDestroy() {
        val waiting = pending
        pending = null
        onPicked = null
        waiting?.error("destroyed", "Kasho was restarted while the picker was open", null)
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "createDocument" -> {
                val name = call.argument<String>("name")
                val mime = call.argument<String>("mime")
                val bytes = call.argument<ByteArray>("bytes")
                if (name == null || mime == null || bytes == null) {
                    result.error("args", "name, mime and bytes are required", null)
                    return
                }
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType(mime)
                    .putExtra(Intent.EXTRA_TITLE, name)
                pick(intent, result) { uri ->
                    io(result) {
                        val out = activity.contentResolver.openOutputStream(uri, "wt")
                            ?: throw IllegalStateException("no stream")
                        out.use { it.write(bytes) }
                        true
                    }
                }
            }
            "openDocument" -> {
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType("*/*")
                pick(intent, result) { uri ->
                    io(result) {
                        val input = activity.contentResolver.openInputStream(uri)
                            ?: throw IllegalStateException("no stream")
                        input.use { stream -> readCapped(uri, stream) }
                    }
                }
            }
            "setSecure" -> {
                val on = call.arguments as? Boolean ?: false
                applySecure(activity, on)
                activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    .edit().putBoolean(SECURE, on).apply()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Opens the picker; a cancelled one answers null (open) or false (create). */
    private fun pick(intent: Intent, result: MethodChannel.Result, then: (Uri) -> Unit) {
        if (onPicked != null) {
            result.error("busy", "a picker is already open", null)
            return
        }
        pending = result
        onPicked = { uri ->
            if (uri == null) {
                result.success(if (intent.action == Intent.ACTION_CREATE_DOCUMENT) false else null)
            } else {
                then(uri)
            }
        }
        try {
            launcher.launch(intent)
        } catch (e: Exception) {
            onPicked = null
            pending = null
            result.error("picker", "no document picker", null)
        }
    }

    /** Reads the document, refusing one over [MAX_BYTES] before holding it all. */
    private fun readCapped(uri: Uri, stream: java.io.InputStream): ByteArray {
        activity.contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)
            ?.use { c ->
                if (c.moveToFirst() && !c.isNull(0) && c.getLong(0) > MAX_BYTES) {
                    throw IllegalStateException("too big")
                }
            }
        // The size can be missing or wrong: stop reading at the cap anyway.
        val out = java.io.ByteArrayOutputStream()
        val buf = ByteArray(64 * 1024)
        while (true) {
            val n = stream.read(buf)
            if (n < 0) break
            if (out.size() + n > MAX_BYTES) throw IllegalStateException("too big")
            out.write(buf, 0, n)
        }
        return out.toByteArray()
    }

    /** Reads or writes off the main thread, answering on it. */
    private fun io(result: MethodChannel.Result, work: () -> Any) {
        Thread {
            val answer = try {
                Result.success(work())
            } catch (e: Throwable) {
                // Includes OutOfMemoryError: never crash the app over a file.
                Result.failure(e)
            }
            main.post {
                answer.fold(
                    onSuccess = { result.success(it) },
                    // Only the kind of failure: never a path or content.
                    onFailure = { result.error("io", it.javaClass.simpleName, null) },
                )
            }
        }.start()
    }

    companion object {
        const val NAME = "com.kashoapp.kasho/documents"
        private const val PREFS = "kasho_window"
        private const val SECURE = "secure"

        /** Backups are kilobytes; refuse anything absurd rather than run out of memory. */
        private const val MAX_BYTES = 64 * 1024 * 1024

        /** Re-applies the stored FLAG_SECURE choice; call from onCreate. */
        fun restoreSecure(activity: Activity) {
            val on = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getBoolean(SECURE, false)
            applySecure(activity, on)
        }

        private fun applySecure(activity: Activity, on: Boolean) {
            if (on) {
                activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
        }
    }
}
