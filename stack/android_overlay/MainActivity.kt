package com.ryzkeos.peso_stack

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val main_handler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "call" -> run_async(result) {
                        provider_call(
                            call.argument<String>("method") ?: "",
                            call.argument<String>("request") ?: "{}",
                        )
                    }
                    "read_photo" -> run_async(result) {
                        read_photo(call.argument<String>("uri") ?: "")
                    }
                    "is_installed" -> result.success(launch_intent() != null)
                    "open_array" -> result.success(open_array())
                    else -> result.notImplemented()
                }
            }
    }

    private fun run_async(result: MethodChannel.Result, body: () -> Any?) {
        worker.execute {
            try {
                val value = body()
                main_handler.post { result.success(value) }
            } catch (error: Exception) {
                main_handler.post { result.error("failed", error.message, null) }
            }
        }
    }

    private fun not_ready(): String =
        """{"ok":false,"error":{"code":"array_not_ready","message":"Open Peso Collector once, then try again."}}"""

    private fun provider_call(method: String, request: String): String {
        val extras = Bundle()
        extras.putString("request", request)
        return try {
            @Suppress("DEPRECATION")
            val out = contentResolver.call(Uri.parse(BASE), method, null, extras)
            out?.getString("response") ?: not_ready()
        } catch (error: Exception) {
            not_ready()
        }
    }

    private fun read_photo(uri: String): String? {
        val parsed = Uri.parse(uri)
        val parts = parsed.pathSegments
        val cache_name = when {
            parts.size == 3 && parts[0] == "photo" -> parts[0] + "_" + parts[1] + "_" + parts[2] + ".img"
            parts.size == 2 && parts[0] == "avatar" -> {
                val version = parsed.getQueryParameter("v").orEmpty().replace(Regex("[^A-Za-z0-9._-]"), "_")
                parts[0] + "_" + parts[1] + "_" + version + ".img"
            }
            else -> return null
        }
        val dir = File(cacheDir, "photos")
        if (!dir.exists()) dir.mkdirs()
        val target = File(dir, cache_name)
        val fresh = target.exists() &&
            System.currentTimeMillis() - target.lastModified() < CACHE_MS
        if (fresh) return target.absolutePath
        val stream = try {
            contentResolver.openInputStream(parsed)
        } catch (error: Exception) {
            null
        } ?: return null
        val temp = File(dir, target.name + ".part")
        stream.use { input -> temp.outputStream().use { output -> input.copyTo(output) } }
        if (temp.length() == 0L) {
            temp.delete()
            return null
        }
        if (target.exists()) target.delete()
        temp.renameTo(target)
        return target.absolutePath
    }

    private fun launch_intent(): Intent? = packageManager.getLaunchIntentForPackage(PACKAGE)

    private fun open_array(): Boolean {
        val intent = launch_intent() ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }


    companion object {
        const val CHANNEL = "peso_stack/array"
        const val PACKAGE = "com.ryzkeos.peso_collector"
        const val BASE = "content://com.ryzkeos.peso_collector.queue"
        const val CACHE_MS = 10 * 60 * 1000L
    }
}
