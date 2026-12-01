package com.ryzkeos.peso_collector

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteException
import android.net.Uri
import android.os.Bundle
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

private class PlaceError(val code: String, override val message: String) : Exception(message)

class PlacesProvider : ContentProvider() {

    override fun onCreate(): Boolean = true

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle {
        val out = Bundle()
        out.putString("response", respond(method, extras?.getString("request")))
        return out
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selection_args: Array<out String>?,
        sort_order: String?,
    ): Cursor? = null

    override fun getType(uri: Uri): String? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun delete(uri: Uri, selection: String?, selection_args: Array<out String>?): Int = 0

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selection_args: Array<out String>?,
    ): Int = 0

    private fun respond(method: String, raw: String?): String {
        return try {
            val request = if (raw.isNullOrEmpty()) JSONObject() else JSONObject(raw)
            val data = dispatch(method, request)
            JSONObject().put("ok", true).put("data", data).toString()
        } catch (e: PlaceError) {
            failure(e.code, e.message)
        } catch (e: JSONException) {
            failure("bad_request", "That request is not valid.")
        } catch (e: SQLiteException) {
            failure("array_not_ready", "Open Peso Collector once, then try again.")
        } catch (e: Exception) {
            failure("bad_request", "Something went wrong. Try again.")
        }
    }

    private fun failure(code: String, message: String): String {
        val error = JSONObject().put("code", code).put("message", message)
        return JSONObject().put("ok", false).put("error", error).toString()
    }

    private fun not_ready() = PlaceError("array_not_ready", "Open Peso Collector once, then try again.")

    private fun dispatch(method: String, request: JSONObject): JSONObject {
        val db = open_database()
        try {
            if (method == "ping") return JSONObject().put("version", 1)
            val user_id = authorize(db, text(request, "token"))
            return when (method) {
                "my_place" -> my_place(db, user_id)
                "set_place" -> set_place(db, user_id, request)
                "clear_place" -> clear_place(db, user_id)
                "list_places" -> list_places(db, user_id, request)
                "seller_place" -> seller_place(db, request)
                "place_items" -> place_items(db, request)
                else -> throw PlaceError("bad_request", "That request is not supported.")
            }
        } finally {
            db.close()
        }
    }

    private fun open_database(): SQLiteDatabase {
        val ctx = context ?: throw not_ready()
        val file = ctx.getDatabasePath("peso_collector.db")
        if (!file.exists()) throw not_ready()
        val db = try {
            SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READWRITE)
        } catch (e: SQLiteException) {
            throw not_ready()
        }
        try {
            db.setForeignKeyConstraintsEnabled(true)
            db.rawQuery("PRAGMA busy_timeout = 5000", null).use { it.moveToFirst() }
            if (db.version < 4) throw not_ready()
        } catch (e: Exception) {
            db.close()
            if (e is PlaceError) throw e
            throw not_ready()
        }
        return db
    }

    private fun text(request: JSONObject, key: String): String =
        if (request.isNull(key)) "" else request.optString(key, "")

    private fun scalar(db: SQLiteDatabase, sql: String, vararg args: Any): Long =
        db.rawQuery(sql, Array(args.size) { args[it].toString() }).use {
            if (it.moveToFirst()) it.getLong(0) else 0L
        }

    private fun limit_of(request: JSONObject, fallback: Int, max: Int): Int {
        if (!request.has("limit") || request.isNull("limit")) return fallback
        return request.optInt("limit", fallback).coerceIn(1, max)
    }

    private fun authorize(db: SQLiteDatabase, token: String): Long {
        if (token.isEmpty()) throw PlaceError("unauthorized", "Sign in again.")
        val stamp = System.currentTimeMillis()
        val found = db.rawQuery(
            "SELECT user_id, last_used_at FROM sessions WHERE token = ?",
            arrayOf(token),
        ).use {
            if (it.moveToFirst()) Pair(it.getLong(0), it.getLong(1)) else null
        } ?: throw PlaceError("unauthorized", "Sign in again.")
        if (stamp - found.second > SESSION_MILLIS) {
            db.execSQL("DELETE FROM sessions WHERE token = ?", arrayOf<Any>(token))
            throw PlaceError("unauthorized", "Sign in again.")
        }
        db.execSQL(
            "UPDATE sessions SET last_used_at = ? WHERE token = ?",
            arrayOf<Any>(stamp, token),
        )
        return found.first
    }

    private fun place_json(c: Cursor): JSONObject =
        JSONObject()
            .put("lat", c.getDouble(c.getColumnIndexOrThrow("lat")))
            .put("lng", c.getDouble(c.getColumnIndexOrThrow("lng")))
            .put("label", c.getString(c.getColumnIndexOrThrow("label")))
            .put("updated_at", c.getLong(c.getColumnIndexOrThrow("updated_at")))

    private fun my_place(db: SQLiteDatabase, user_id: Long): JSONObject {
        val place = db.rawQuery(
            "SELECT lat, lng, label, updated_at FROM places WHERE user_id = ?",
            arrayOf(user_id.toString()),
        ).use { if (it.moveToFirst()) place_json(it) else null }
        return JSONObject().put("place", place ?: JSONObject.NULL)
    }

    private fun set_place(db: SQLiteDatabase, user_id: Long, request: JSONObject): JSONObject {
        val lat = number(request, "lat")
        val lng = number(request, "lng")
        if (lat < -90.0 || lat > 90.0 || lng < -180.0 || lng > 180.0) {
            throw PlaceError("bad_request", "That location is not on the map.")
        }
        val label = text(request, "label").trim().take(60)
        val stamp = System.currentTimeMillis()
        db.execSQL(
            "INSERT OR REPLACE INTO places (user_id, lat, lng, label, updated_at) VALUES (?, ?, ?, ?, ?)",
            arrayOf<Any>(user_id, lat, lng, label, stamp),
        )
        return my_place(db, user_id)
    }

    private fun number(request: JSONObject, key: String): Double {
        if (!request.has(key) || request.isNull(key)) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        val value = try {
            request.getDouble(key)
        } catch (e: JSONException) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        if (value.isNaN() || value.isInfinite()) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        return value
    }

    private fun clear_place(db: SQLiteDatabase, user_id: Long): JSONObject {
        db.execSQL("DELETE FROM places WHERE user_id = ?", arrayOf<Any>(user_id))
        return JSONObject()
    }

    private fun list_places(db: SQLiteDatabase, user_id: Long, request: JSONObject): JSONObject {
        val limit = limit_of(request, 50, 100)
        val places = JSONArray()
        db.rawQuery(
            """
            SELECT p.user_id AS owner_id, u.full_name AS owner_name, p.lat, p.lng, p.label, p.updated_at,
              (SELECT COUNT(*) FROM listings l WHERE l.seller_id = p.user_id AND l.status = 'active') AS item_count
            FROM places p JOIN users u ON u.id = p.user_id
            WHERE p.user_id != ?
              AND EXISTS (SELECT 1 FROM listings l WHERE l.seller_id = p.user_id AND l.status = 'active')
            ORDER BY p.updated_at DESC, p.user_id DESC
            LIMIT $limit
            """.trimIndent(),
            arrayOf(user_id.toString()),
        ).use {
            while (it.moveToNext()) {
                places.put(
                    place_json(it)
                        .put("owner_id", it.getLong(it.getColumnIndexOrThrow("owner_id")))
                        .put("owner_name", it.getString(it.getColumnIndexOrThrow("owner_name")))
                        .put("item_count", it.getInt(it.getColumnIndexOrThrow("item_count"))),
                )
            }
        }
        return JSONObject().put("places", places)
    }

    private fun seller_place(db: SQLiteDatabase, request: JSONObject): JSONObject {
        if (!request.has("owner_id") || request.isNull("owner_id")) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        val owner_id = try {
            request.getLong("owner_id")
        } catch (e: JSONException) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        val found = db.rawQuery(
            """
            SELECT p.user_id AS owner_id, u.full_name AS owner_name, p.lat, p.lng, p.label, p.updated_at,
              (SELECT COUNT(*) FROM listings l WHERE l.seller_id = p.user_id AND l.status = 'active') AS item_count
            FROM places p JOIN users u ON u.id = p.user_id
            WHERE p.user_id = ?
            """.trimIndent(),
            arrayOf(owner_id.toString()),
        ).use {
            if (!it.moveToFirst()) null
            else place_json(it)
                .put("owner_id", it.getLong(it.getColumnIndexOrThrow("owner_id")))
                .put("owner_name", it.getString(it.getColumnIndexOrThrow("owner_name")))
                .put("item_count", it.getInt(it.getColumnIndexOrThrow("item_count")))
        } ?: throw PlaceError("not_found", "That seller has no meeting point.")
        return JSONObject().put("place", found)
    }

    private fun place_items(db: SQLiteDatabase, request: JSONObject): JSONObject {
        if (!request.has("owner_id") || request.isNull("owner_id")) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        val owner_id = try {
            request.getLong("owner_id")
        } catch (e: JSONException) {
            throw PlaceError("bad_request", "That request is not valid.")
        }
        if (scalar(db, "SELECT COUNT(*) FROM users WHERE id = ?", owner_id) == 0L) {
            throw PlaceError("not_found", "That seller was not found.")
        }
        val limit = limit_of(request, 20, 50)
        val items = JSONArray()
        db.rawQuery(
            """
            SELECT l.id, l.denomination, l.series, l.year, l.item_condition, l.price, l.offer, l.is_rare,
              (SELECT COUNT(*) FROM line_entries e WHERE e.listing_id = l.id AND e.status IN ('waiting', 'turn')) AS line_length
            FROM listings l
            WHERE l.seller_id = ? AND l.status = 'active'
            ORDER BY l.created_at DESC, l.id DESC
            LIMIT $limit
            """.trimIndent(),
            arrayOf(owner_id.toString()),
        ).use {
            while (it.moveToNext()) {
                val offer = it.getString(it.getColumnIndexOrThrow("offer"))
                items.put(
                    JSONObject()
                        .put("id", it.getLong(it.getColumnIndexOrThrow("id")))
                        .put("denomination", it.getString(it.getColumnIndexOrThrow("denomination")))
                        .put("series", it.getString(it.getColumnIndexOrThrow("series")))
                        .put("year", it.getInt(it.getColumnIndexOrThrow("year")))
                        .put("condition", it.getString(it.getColumnIndexOrThrow("item_condition")))
                        .put("price", if (offer == "swap") 0 else it.getLong(it.getColumnIndexOrThrow("price")))
                        .put("offer", offer)
                        .put("is_rare", it.getInt(it.getColumnIndexOrThrow("is_rare")) != 0)
                        .put("line_length", it.getInt(it.getColumnIndexOrThrow("line_length"))),
                )
            }
        }
        return JSONObject().put("items", items)
    }

    companion object {
        private const val SESSION_MILLIS = 30L * 24 * 3600 * 1000
    }
}
