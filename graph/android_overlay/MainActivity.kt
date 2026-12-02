package com.ryzkeos.peso_graph

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "peso_graph/array")
            .setMethodCallHandler { call, result -> handle(call, result) }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "call" -> {
                val authority = call.argument<String>("authority")
                val method = call.argument<String>("method")
                val request = call.argument<String>("request") ?: "{}"
                if (authority == null || method == null) {
                    result.error("bad_args", "authority and method are required", null)
                    return
                }
                worker.execute {
                    val response = call_provider(authority, method, request)
                    runOnUiThread { result.success(response) }
                }
            }
            "is_installed" -> result.success(is_installed())
            "open_array" -> result.success(open_array())
            "read_photo" -> {
                val uri = call.argument<String>("uri") ?: ""
                worker.execute {
                    val path = read_photo(uri)
                    runOnUiThread { result.success(path) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun read_photo(uri: String): String? {
        val parsed = Uri.parse(uri)
        val parts = parsed.pathSegments
        val name = when {
            parts.size == 3 && parts[0] == "photo" -> "photo_${parts[1]}_${parts[2]}.img"
            parts.size == 2 && parts[0] == "avatar" -> {
                val version = parsed.getQueryParameter("v").orEmpty().replace(Regex("[^A-Za-z0-9._-]"), "_")
                "avatar_${parts[1]}_$version.img"
            }
            else -> return null
        }
        val dir = File(cacheDir, "photos")
        dir.mkdirs()
        val target = File(dir, name)
        return try {
            contentResolver.openInputStream(parsed)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: return null
            target.absolutePath
        } catch (error: Exception) {
            null
        }
    }

    private fun failure(code: String, message: String): String {
        val error = JSONObject().put("code", code).put("message", message)
        return JSONObject().put("ok", false).put("error", error).toString()
    }

    private fun call_provider(authority: String, method: String, request: String): String {
        return try {
            val extras = Bundle()
            extras.putString("request", request)
            val out = contentResolver.call(Uri.parse("content://$authority"), method, null, extras)
            out?.getString("response")
                ?: failure("array_not_ready", "Open Peso Collector once, then try again.")
        } catch (e: IllegalArgumentException) {
            failure("array_outdated", "Update Peso Collector to the latest version.")
        } catch (e: SecurityException) {
            failure("array_outdated", "Update Peso Collector to the latest version.")
        } catch (e: Exception) {
            failure("array_not_ready", "Open Peso Collector once, then try again.")
        }
    }

    private fun is_installed(): Boolean {
        return try {
            packageManager.getPackageInfo(ARRAY_PACKAGE, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun open_array(): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(ARRAY_PACKAGE) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }

    companion object {
        private const val ARRAY_PACKAGE = "com.ryzkeos.peso_collector"
    }
}
