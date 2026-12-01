package com.ryzkeos.peso_queue

import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val channel_name = "peso_queue/array"
    private val array_package = "com.ryzkeos.peso_collector"
    private val base_uri: Uri = Uri.parse("content://com.ryzkeos.peso_collector.queue")
    private val worker = Executors.newSingleThreadExecutor()
    private val main_handler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel_name).setMethodCallHandler { call, result ->
            when (call.method) {
                "call" -> {
                    val method = call.argument<String>("method").orEmpty()
                    val request = call.argument<String>("request").orEmpty()
                    background(result) { provider_call(method, request) }
                }
                "read_photo" -> {
                    val uri = call.argument<String>("uri").orEmpty()
                    background(result) { read_photo(uri) }
                }
                "is_installed" -> result.success(is_installed())
                "open_array" -> result.success(open_array())
                else -> result.notImplemented()
            }
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            val value = try {
                work()
            } catch (error: Exception) {
                null
            }
            main_handler.post { result.success(value) }
        }
    }

    private fun not_ready(): String {
        val error = JSONObject()
            .put("code", "array_not_ready")
            .put("message", "Open Peso Collector once, then try again.")
        return JSONObject().put("ok", false).put("error", error).toString()
    }

    private fun provider_call(method: String, request: String): String {
        return try {
            val extras = Bundle()
            extras.putString("request", request)
            val bundle = contentResolver.call(base_uri, method, null, extras)
            bundle?.getString("response") ?: not_ready()
        } catch (error: Exception) {
            not_ready()
        }
    }

    private fun read_photo(uri: String): String? {
        val parsed = Uri.parse(uri)
        val segments = parsed.pathSegments
        val name = when {
            segments.size == 3 && segments[0] == "photo" -> "photo_${segments[1]}_${segments[2]}.img"
            segments.size == 2 && segments[0] == "avatar" -> {
                val version = parsed.getQueryParameter("v").orEmpty().replace(Regex("[^A-Za-z0-9._-]"), "_")
                "avatar_${segments[1]}_$version.img"
            }
            else -> return null
        }
        val folder = File(cacheDir, "photos")
        folder.mkdirs()
        val target = File(folder, name)
        return try {
            contentResolver.openInputStream(parsed)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: return null
            target.absolutePath
        } catch (error: Exception) {
            null
        }
    }

    private fun is_installed(): Boolean {
        return try {
            packageManager.getPackageInfo(array_package, 0)
            true
        } catch (error: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun open_array(): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(array_package) ?: return false
        intent.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }
}
