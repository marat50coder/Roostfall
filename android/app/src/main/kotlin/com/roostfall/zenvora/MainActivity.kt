package com.roostfall.zenvora

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val pipeName = "zenvora.nest.picker"
    private val ticket = 0x4E21
    private var sink: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pipeName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> {
                        val many = call.argument<Boolean>("many") ?: false
                        val types = call.argument<List<String>>("types") ?: emptyList()
                        beginPick(many, types, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun beginPick(
        many: Boolean,
        types: List<String>,
        result: MethodChannel.Result,
    ) {
        sink?.success(emptyList<String>())
        sink = result
        val allowed = types.filter { it.contains("/") }
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, many)
            when {
                allowed.isEmpty() -> type = "*/*"
                allowed.size == 1 -> type = allowed[0]
                else -> {
                    type = "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, allowed.toTypedArray())
                }
            }
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(Intent.createChooser(intent, null), ticket)
        } catch (_: Exception) {
            sink = null
            result.success(emptyList<String>())
        }
    }

    @Deprecated("Legacy picker result path")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != ticket) return
        val reply = sink
        sink = null
        if (reply == null) return
        if (resultCode != Activity.RESULT_OK || data == null) {
            reply.success(emptyList<String>())
            return
        }
        reply.success(collectUris(data))
    }

    private fun collectUris(data: Intent): List<String> {
        val bag = ArrayList<String>()
        val clip = data.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) {
                bag.add(clip.getItemAt(i).uri.toString())
            }
        } else {
            data.data?.let { bag.add(it.toString()) }
        }
        return bag
    }
}
