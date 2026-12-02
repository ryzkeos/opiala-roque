package com.ryzkeos.peso_collector

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteException
import android.net.Uri
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.util.Base64
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.FileNotFoundException
import java.security.MessageDigest
import java.security.SecureRandom

private class ApiError(val code: String, override val message: String) : Exception(message)

class QueueProvider : ContentProvider() {

    private val email_pattern = Regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")

    private val slot_titles = listOf(
        "PHP 1000 Bill", "PHP 500 Bill", "PHP 200 Bill", "PHP 100 Bill", "PHP 50 Bill", "PHP 20 Bill",
        "20 Peso Coin", "10 Peso Coin", "5 Peso Coin", "1 Peso Coin",
        "Commemorative", "Error / Misprint",
    )

    private val slot_labels = listOf(
        "PHP 1000", "PHP 500", "PHP 200", "PHP 100", "PHP 50", "PHP 20",
        "20 peso coin", "10 peso coin", "5 peso coin", "1 peso coin",
        "Commemorative", "Error / misprint",
    )

    private val slot_cells = listOf(6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 12, 12)

    override fun onCreate(): Boolean = true

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle {
        val out = Bundle()
        out.putString("response", respond(method, extras?.getString("request")))
        return out
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor? {
        if (mode != "r") throw FileNotFoundException("read only")
        val parts = uri.pathSegments
        val token = uri.getQueryParameter("token") ?: throw FileNotFoundException("no token")
        val is_item_photo = parts.size == 3 && parts[0] == "photo"
        val is_avatar = parts.size == 2 && parts[0] == "avatar"
        if (!is_item_photo && !is_avatar) throw FileNotFoundException("bad path")
        val db = try {
            open_database()
        } catch (e: ApiError) {
            throw FileNotFoundException("not ready")
        }
        try {
            try {
                authorize(db, token, false)
            } catch (e: ApiError) {
                throw FileNotFoundException("unauthorized")
            }
            val name = if (is_avatar) {
                val user_id = parts[1].toLongOrNull() ?: throw FileNotFoundException("bad user")
                db.rawQuery(
                    "SELECT avatar FROM users WHERE id = ?",
                    arrayOf(user_id.toString()),
                ).use {
                    if (!it.moveToFirst() || it.isNull(0)) throw FileNotFoundException("no photo")
                    it.getString(0)
                }
            } else {
                val item_id = parts[1].toLongOrNull() ?: throw FileNotFoundException("bad item")
                val column = when (parts[2]) {
                    "front" -> "front_photo"
                    "back" -> "back_photo"
                    else -> throw FileNotFoundException("bad side")
                }
                db.rawQuery(
                    "SELECT $column, status FROM listings WHERE id = ?",
                    arrayOf(item_id.toString()),
                ).use {
                    if (!it.moveToFirst()) throw FileNotFoundException("no item")
                    val status = it.getString(1)
                    val visible = status == "active" || status == "collected"
                    if (!visible || it.isNull(0)) throw FileNotFoundException("no photo")
                    it.getString(0)
                }
            }
            val file = photo_file(name) ?: throw FileNotFoundException("no photo")
            if (!file.exists()) throw FileNotFoundException("no photo")
            return ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        } finally {
            db.close()
        }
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
        } catch (e: ApiError) {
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

    private fun dispatch(method: String, request: JSONObject): JSONObject {
        if (method == "ping") return JSONObject().put("version", 4)
        val db = open_database()
        try {
            return when (method) {
                "sign_up" -> sign_up(db, request)
                "sign_in" -> sign_in(db, request)
                "sign_out" -> sign_out(db, request)
                "me" -> me(db, request)
                "list_items" -> list_items(db, request)
                "get_item" -> get_item(db, request)
                "join_line" -> join_line(db, request)
                "leave_line" -> leave_line(db, request)
                "my_lines" -> my_lines(db, request)
                "owner_lines" -> owner_lines(db, request)
                "approve_buyer" -> approve_buyer(db, request)
                "reject_buyer" -> reject_buyer(db, request)
                "send_message" -> send_message(db, request)
                "list_collectors" -> list_collectors(db, request)
                "get_collection" -> get_collection(db, request)
                "get_slot" -> get_slot(db, request)
                else -> throw ApiError("bad_request", "That request is not supported.")
            }
        } finally {
            db.close()
        }
    }

    private fun not_ready() = ApiError("array_not_ready", "Open Peso Collector once, then try again.")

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
            if (db.version < 3) throw not_ready()
        } catch (e: Exception) {
            db.close()
            if (e is ApiError) throw e
            throw not_ready()
        }
        return db
    }

    private fun now(): Long = System.currentTimeMillis()

    private inline fun <T> transaction(db: SQLiteDatabase, body: () -> T): T {
        db.beginTransactionNonExclusive()
        try {
            val result = body()
            db.setTransactionSuccessful()
            return result
        } finally {
            db.endTransaction()
        }
    }

    private fun text(request: JSONObject, key: String): String =
        if (request.isNull(key)) "" else request.optString(key, "")

    private fun number(request: JSONObject, key: String): Long {
        if (!request.has(key) || request.isNull(key)) {
            throw ApiError("bad_request", "That request is not valid.")
        }
        return try {
            request.getLong(key)
        } catch (e: JSONException) {
            throw ApiError("bad_request", "That request is not valid.")
        }
    }

    private fun scalar(db: SQLiteDatabase, sql: String, vararg args: Any): Long =
        db.rawQuery(sql, Array(args.size) { args[it].toString() }).use {
            if (it.moveToFirst()) it.getLong(0) else 0L
        }

    private fun random_text(length: Int, flags: Int): String {
        val bytes = ByteArray(length)
        SecureRandom().nextBytes(bytes)
        return Base64.encodeToString(bytes, flags)
    }

    private fun sha256(vararg parts: ByteArray): ByteArray {
        val digest = MessageDigest.getInstance("SHA-256")
        for (part in parts) digest.update(part)
        return digest.digest()
    }

    private fun hash_password(password: String, salt: String): String {
        val salt_bytes = salt.toByteArray(Charsets.UTF_8)
        var digest = sha256("$salt:$password".toByteArray(Charsets.UTF_8))
        for (i in 0 until 20000) {
            digest = sha256(digest, salt_bytes)
        }
        return Base64.encodeToString(digest, Base64.URL_SAFE or Base64.NO_WRAP)
    }

    private fun new_session(db: SQLiteDatabase, user_id: Long): String {
        val token = random_text(32, Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)
        val stamp = now()
        db.execSQL(
            "INSERT INTO sessions (token, user_id, created_at, last_used_at) VALUES (?, ?, ?, ?)",
            arrayOf<Any>(token, user_id, stamp, stamp),
        )
        return token
    }

    private fun authorize(db: SQLiteDatabase, token: String, touch: Boolean): Long {
        if (token.isEmpty()) throw ApiError("unauthorized", "Sign in again.")
        val stamp = now()
        val found = db.rawQuery(
            "SELECT user_id, last_used_at FROM sessions WHERE token = ?",
            arrayOf(token),
        ).use {
            if (it.moveToFirst()) Pair(it.getLong(0), it.getLong(1)) else null
        } ?: throw ApiError("unauthorized", "Sign in again.")
        if (stamp - found.second > SESSION_MILLIS) {
            db.execSQL("DELETE FROM sessions WHERE token = ?", arrayOf<Any>(token))
            throw ApiError("unauthorized", "Sign in again.")
        }
        if (touch) {
            db.execSQL(
                "UPDATE sessions SET last_used_at = ? WHERE token = ?",
                arrayOf<Any>(stamp, token),
            )
        }
        return found.first
    }

    private fun user_json(db: SQLiteDatabase, user_id: Long): JSONObject =
        db.rawQuery(
            "SELECT id, full_name, email, mobile, avatar FROM users WHERE id = ?",
            arrayOf(user_id.toString()),
        ).use {
            if (!it.moveToFirst()) throw ApiError("unauthorized", "Sign in again.")
            val avatar = if (it.isNull(4)) null else it.getString(4)
            val photo = avatar?.let { name -> photo_file(name) }
            val json = JSONObject()
                .put("id", it.getLong(0))
                .put("full_name", it.getString(1))
                .put("email", it.getString(2))
                .put("mobile", it.getString(3))
                .put("avatar", avatar ?: JSONObject.NULL)
                .put("has_avatar", photo != null && photo.exists())
            if (photo != null && photo.exists()) json.put("avatar_uri", Uri.encode(avatar ?: ""))
            json
        }

    private fun sign_up(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val full_name = text(request, "full_name").trim()
        val email = text(request, "email").trim().lowercase()
        val mobile = text(request, "mobile").trim()
        val password = text(request, "password")
        if (full_name.isEmpty()) throw ApiError("bad_request", "Enter your full name.")
        if (!email_pattern.matches(email)) throw ApiError("bad_request", "Enter a valid email address.")
        if (mobile.count { it.isDigit() } < 10) {
            throw ApiError("bad_request", "Enter a valid mobile number.")
        }
        if (password.length < 8) {
            throw ApiError("bad_request", "Use a password with at least 8 characters.")
        }
        return transaction(db) {
            if (scalar(db, "SELECT COUNT(*) FROM users WHERE email = ?", email) > 0) {
                throw ApiError("conflict", "An account with this email already exists.")
            }
            val salt = random_text(16, Base64.URL_SAFE or Base64.NO_WRAP)
            db.execSQL(
                "INSERT INTO users (full_name, email, mobile, salt, password_hash, created_at) VALUES (?, ?, ?, ?, ?, ?)",
                arrayOf<Any>(full_name, email, mobile, salt, hash_password(password, salt), now()),
            )
            val user_id = scalar(db, "SELECT id FROM users WHERE email = ?", email)
            val token = new_session(db, user_id)
            JSONObject().put("token", token).put("user", user_json(db, user_id))
        }
    }

    private fun sign_in(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val email = text(request, "email").trim().lowercase()
        val password = text(request, "password")
        if (email.isEmpty() || password.isEmpty()) {
            throw ApiError("bad_request", "Enter your email and password.")
        }
        val stamp = now()
        val state = db.rawQuery(
            "SELECT fails, locked_until FROM auth_attempts WHERE email = ?",
            arrayOf(email),
        ).use {
            if (it.moveToFirst()) Pair(it.getLong(0), it.getLong(1)) else Pair(0L, 0L)
        }
        if (state.second > stamp) throw locked_error(state.second - stamp)
        val row = db.rawQuery(
            "SELECT id, salt, password_hash FROM users WHERE email = ?",
            arrayOf(email),
        ).use {
            if (it.moveToFirst()) Triple(it.getLong(0), it.getString(1), it.getString(2)) else null
        }
        val ok = row != null && MessageDigest.isEqual(
            hash_password(password, row.second).toByteArray(Charsets.UTF_8),
            row.third.toByteArray(Charsets.UTF_8),
        )
        if (!ok) {
            val fails = state.first + 1
            val locked = fails >= MAX_FAILS
            transaction(db) {
                db.execSQL(
                    "INSERT OR REPLACE INTO auth_attempts (email, fails, locked_until) VALUES (?, ?, ?)",
                    arrayOf<Any>(email, if (locked) 0L else fails, if (locked) stamp + LOCK_MILLIS else 0L),
                )
            }
            if (locked) throw locked_error(LOCK_MILLIS)
            throw ApiError("unauthorized", "Wrong email or password.")
        }
        return transaction(db) {
            db.execSQL("DELETE FROM auth_attempts WHERE email = ?", arrayOf<Any>(email))
            db.execSQL(
                "DELETE FROM sessions WHERE last_used_at < ?",
                arrayOf<Any>(stamp - SESSION_MILLIS),
            )
            val token = new_session(db, row!!.first)
            JSONObject().put("token", token).put("user", user_json(db, row.first))
        }
    }

    private fun locked_error(remaining: Long): ApiError {
        val seconds = (remaining + 999) / 1000
        return ApiError("locked", "Too many tries. Try again in $seconds seconds.")
    }

    private fun sign_out(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val token = text(request, "token")
        if (token.isNotEmpty()) {
            db.execSQL("DELETE FROM sessions WHERE token = ?", arrayOf<Any>(token))
        }
        return JSONObject()
    }

    private fun me(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        return JSONObject().put("user", user_json(db, user_id))
    }

    private fun advance(db: SQLiteDatabase, listing_id: Long) {
        if (db.inTransaction()) {
            advance_rows(db, listing_id)
        } else {
            transaction(db) { advance_rows(db, listing_id) }
        }
    }

    private fun advance_rows(db: SQLiteDatabase, listing_id: Long) {
        val stamp = now()
        db.execSQL(
            "UPDATE line_entries SET status = 'expired', updated_at = ? WHERE listing_id = ? AND status = 'turn' AND turn_until < ?",
            arrayOf<Any>(stamp, listing_id, stamp),
        )
        val active = db.rawQuery(
            "SELECT status FROM listings WHERE id = ?",
            arrayOf(listing_id.toString()),
        ).use { it.moveToFirst() && it.getString(0) == "active" }
        if (!active) {
            db.execSQL(
                "UPDATE line_entries SET status = 'closed', updated_at = ? WHERE listing_id = ? AND status IN ('waiting', 'turn')",
                arrayOf<Any>(stamp, listing_id),
            )
            db.execSQL(
                "UPDATE line_entries SET status = 'done', updated_at = ? WHERE listing_id = ? AND status = 'availed'",
                arrayOf<Any>(stamp, listing_id),
            )
            return
        }
        if (scalar(db, "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND status = 'turn'", listing_id) > 0) {
            return
        }
        if (scalar(db, "SELECT COUNT(*) FROM orders WHERE listing_id = ? AND status IN ('pending', 'paid')", listing_id) > 0) {
            return
        }
        val next = db.rawQuery(
            "SELECT seq FROM line_entries WHERE listing_id = ? AND status = 'waiting' ORDER BY seq ASC LIMIT 1",
            arrayOf(listing_id.toString()),
        ).use { if (it.moveToFirst()) it.getLong(0) else null } ?: return
        db.execSQL(
            "UPDATE line_entries SET status = 'turn', turn_at = ?, turn_until = ?, updated_at = ? WHERE seq = ?",
            arrayOf<Any>(stamp, stamp + TURN_MILLIS, stamp, next),
        )
    }

    private fun advance_all(db: SQLiteDatabase) {
        val ids = ArrayList<Long>()
        db.rawQuery(
            "SELECT DISTINCT listing_id FROM line_entries WHERE status IN ('waiting', 'turn', 'availed')",
            null,
        ).use { while (it.moveToNext()) ids.add(it.getLong(0)) }
        for (id in ids) advance(db, id)
    }

    private fun photo_file(name: String?): File? {
        val ctx = context ?: return null
        if (name.isNullOrEmpty()) return null
        val dir = File(ctx.getDir("flutter", Context.MODE_PRIVATE), "photos")
        val file = File(dir, name)
        return if (file.canonicalPath.startsWith(dir.canonicalPath + File.separator)) file else null
    }

    private val item_columns = """
        l.id, l.seller_id, u.full_name AS owner_name, l.denomination, l.slot_index, l.series_index AS cell_index,
        l.series, l.year, l.item_condition, l.price, l.offer, l.serial, l.notes, l.is_rare, l.status,
        l.front_photo, l.back_photo,
        (SELECT COUNT(*) FROM line_entries e WHERE e.listing_id = l.id AND e.status IN ('waiting', 'turn')) AS line_length
    """

    private fun item_json(c: Cursor, viewer_id: Long): JSONObject {
        fun col(name: String) = c.getColumnIndexOrThrow(name)
        val owner_id = c.getLong(col("seller_id"))
        val status = c.getString(col("status"))
        val offer = c.getString(col("offer"))
        val front = if (c.isNull(col("front_photo"))) null else c.getString(col("front_photo"))
        val back = if (c.isNull(col("back_photo"))) null else c.getString(col("back_photo"))
        val hide_private = status == "collected" && owner_id != viewer_id
        return JSONObject()
            .put("id", c.getLong(col("id")))
            .put("owner_id", owner_id)
            .put("owner_name", c.getString(col("owner_name")))
            .put("denomination", c.getString(col("denomination")))
            .put("slot_index", c.getInt(col("slot_index")))
            .put("cell_index", c.getInt(col("cell_index")))
            .put("series", c.getString(col("series")))
            .put("year", c.getInt(col("year")))
            .put("condition", c.getString(col("item_condition")))
            .put("price", if (offer == "swap") 0 else c.getLong(col("price")))
            .put("offer", offer)
            .put("serial", if (hide_private) "" else c.getString(col("serial")))
            .put("notes", if (hide_private) "" else c.getString(col("notes")))
            .put("is_rare", c.getInt(col("is_rare")) != 0)
            .put("status", status)
            .put("line_length", c.getInt(col("line_length")))
            .put("has_front_photo", photo_file(front)?.exists() == true)
            .put("has_back_photo", photo_file(back)?.exists() == true)
    }

    private fun like_pattern(query: String): String {
        val escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
        return "%$escaped%"
    }

    private fun list_items(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        advance_all(db)
        val limit = (if (request.has("limit") && !request.isNull("limit")) request.optInt("limit", 30) else 30)
            .coerceIn(1, 100)
        val offset = (if (request.has("offset") && !request.isNull("offset")) request.optInt("offset", 0) else 0)
            .coerceAtLeast(0)
        val args = ArrayList<String>()
        val where = StringBuilder("l.status = 'active'")
        if (request.has("owner_id") && !request.isNull("owner_id")) {
            where.append(" AND l.seller_id = ?")
            args.add(number(request, "owner_id").toString())
        } else {
            where.append(" AND l.seller_id != ?")
            args.add(user_id.toString())
        }
        if (request.has("slot_index") && !request.isNull("slot_index")) {
            where.append(" AND l.slot_index = ?")
            args.add(request.optInt("slot_index", -1).toString())
        }
        val query = text(request, "query").trim()
        if (query.isNotEmpty()) {
            where.append(
                """ AND (l.denomination LIKE ? ESCAPE '\' OR l.series LIKE ? ESCAPE '\' OR CAST(l.year AS TEXT) LIKE ? ESCAPE '\' OR l.notes LIKE ? ESCAPE '\')""",
            )
            val pattern = like_pattern(query)
            repeat(4) { args.add(pattern) }
        }
        val arg_array = args.toTypedArray()
        val total = db.rawQuery("SELECT COUNT(*) FROM listings l WHERE $where", arg_array).use {
            if (it.moveToFirst()) it.getLong(0) else 0L
        }
        val sql = "SELECT $item_columns FROM listings l JOIN users u ON u.id = l.seller_id WHERE $where ORDER BY l.created_at DESC, l.id DESC LIMIT $limit OFFSET $offset"
        val items = JSONArray()
        db.rawQuery(sql, arg_array).use { while (it.moveToNext()) items.put(item_json(it, user_id)) }
        return JSONObject().put("items", items).put("total", total)
    }

    private fun load_item(db: SQLiteDatabase, item_id: Long, viewer_id: Long): JSONObject? =
        db.rawQuery(
            "SELECT $item_columns FROM listings l JOIN users u ON u.id = l.seller_id WHERE l.id = ?",
            arrayOf(item_id.toString()),
        ).use {
            if (!it.moveToFirst()) null else item_json(it, viewer_id)
        }

    private fun entry_json(c: Cursor): JSONObject {
        fun nullable(name: String): Any {
            val index = c.getColumnIndexOrThrow(name)
            return if (c.isNull(index)) JSONObject.NULL else c.getLong(index)
        }
        return JSONObject()
            .put("id", c.getLong(c.getColumnIndexOrThrow("seq")))
            .put("item_id", c.getLong(c.getColumnIndexOrThrow("listing_id")))
            .put("status", c.getString(c.getColumnIndexOrThrow("status")))
            .put("joined_at", c.getLong(c.getColumnIndexOrThrow("joined_at")))
            .put("turn_at", nullable("turn_at"))
            .put("turn_until", nullable("turn_until"))
    }

    private fun position_of(db: SQLiteDatabase, listing_id: Long, seq: Long): Long =
        scalar(
            db,
            "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND status IN ('waiting', 'turn') AND seq <= ?",
            listing_id,
            seq,
        )

    private fun line_info(db: SQLiteDatabase, listing_id: Long, user_id: Long): JSONObject {
        val length = scalar(
            db,
            "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND status IN ('waiting', 'turn')",
            listing_id,
        )
        var entry: JSONObject? = null
        var position: Any = JSONObject.NULL
        db.rawQuery(
            "SELECT seq, listing_id, status, joined_at, turn_at, turn_until FROM line_entries WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn', 'availed') LIMIT 1",
            arrayOf(listing_id.toString(), user_id.toString()),
        ).use {
            if (it.moveToFirst()) {
                entry = entry_json(it)
                if (it.getString(it.getColumnIndexOrThrow("status")) != "availed") {
                    position = position_of(db, listing_id, it.getLong(it.getColumnIndexOrThrow("seq")))
                }
            }
        }
        return JSONObject()
            .put("length", length)
            .put("my_entry", entry ?: JSONObject.NULL)
            .put("position", position)
            .put("turn_hours", 24)
    }

    private fun get_item(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        val item_id = number(request, "item_id")
        advance(db, item_id)
        val item = load_item(db, item_id, user_id) ?: throw ApiError("not_found", "That item was not found.")
        val status = item.getString("status")
        if (status != "active" && status != "collected") {
            throw ApiError("item_unavailable", "This item is no longer available.")
        }
        return JSONObject().put("item", item).put("line", line_info(db, item_id, user_id))
    }

    private fun avail_block(db: SQLiteDatabase, user_id: Long, item: JSONObject): String? {
        val slot = item.getInt("slot_index")
        val dup = scalar(
            db,
            "SELECT COUNT(*) FROM listings WHERE seller_id = ? AND slot_index = ? AND LOWER(series) = LOWER(?) AND year = ? AND status != 'sold'",
            user_id,
            slot,
            item.getString("series"),
            item.getInt("year"),
        )
        if (dup > 0) return "You already own this series and year, so you cannot avail it."
        if (slot < 0 || slot >= slot_cells.size) return null
        val taken = scalar(
            db,
            "SELECT COUNT(*) FROM listings WHERE seller_id = ? AND slot_index = ? AND status != 'sold'",
            user_id,
            slot,
        )
        if (taken >= slot_cells[slot]) return "Your ${slot_titles[slot]} slot is full. Make room first."
        return null
    }

    private fun join_line(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        val item_id = number(request, "item_id")
        val buyer_message = text(request, "message").trim()
        if (buyer_message.length > 200) {
            throw ApiError("bad_request", "Keep the message under 200 characters.")
        }
        val offer = if (request.isNull("offer")) 0L else request.optLong("offer", 0L)
        if (offer < 0L || offer > 100000000L) {
            throw ApiError("bad_request", "Enter a valid offer.")
        }
        return transaction(db) {
            advance(db, item_id)
            val item = load_item(db, item_id, user_id) ?: throw ApiError("not_found", "That item was not found.")
            if (item.getString("status") != "active") {
                throw ApiError("item_unavailable", "This item is no longer available.")
            }
            if (item.getLong("owner_id") == user_id) {
                throw ApiError("own_item", "This is your own item.")
            }
            val live = scalar(
                db,
                "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn', 'availed')",
                item_id,
                user_id,
            )
            if (live > 0) throw ApiError("already_in_line", "You are already in line for this item.")
            val rejected = scalar(
                db,
                "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND user_id = ? AND status = 'rejected' AND updated_at > ?",
                item_id,
                user_id,
                now() - TURN_MILLIS,
            )
            if (rejected > 0) {
                throw ApiError("item_unavailable", "The seller did not approve your turn. Try again after 24 hours.")
            }
            val block = avail_block(db, user_id, item)
            if (block != null) throw ApiError("item_unavailable", block)
            val stamp = now()
            db.execSQL(
                "INSERT INTO line_entries (listing_id, user_id, status, joined_at, updated_at, message, offer) VALUES (?, ?, 'waiting', ?, ?, ?, ?)",
                arrayOf<Any>(item_id, user_id, stamp, stamp, buyer_message, offer),
            )
            val note = join_note(buyer_message, offer)
            if (note.isNotEmpty()) {
                val thread_id = ensure_thread(db, item_id, user_id, item.getLong("owner_id"))
                add_system_message(db, thread_id, user_id, note)
            }
            advance(db, item_id)
            JSONObject().put("line", line_info(db, item_id, user_id))
        }
    }

    private fun join_note(message: String, offer: Long): String {
        val parts = ArrayList<String>()
        if (offer > 0L) parts.add("My offer: PHP $offer.")
        if (message.isNotEmpty()) parts.add(message)
        return parts.joinToString(" ")
    }

    private fun send_message(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val seller_id = authorize(db, text(request, "token"), true)
        val item_id = number(request, "item_id")
        val buyer_id = number(request, "buyer_id")
        val message = text(request, "message").trim()
        if (message.isEmpty()) throw ApiError("bad_request", "Write a message first.")
        if (message.length > 200) throw ApiError("bad_request", "Keep the message under 200 characters.")
        return transaction(db) {
            val owner = scalar(db, "SELECT seller_id FROM listings WHERE id = ?", item_id)
            if (owner != seller_id) throw ApiError("forbidden", "You are not the seller of this item.")
            val live = scalar(
                db,
                "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn', 'availed')",
                item_id,
                buyer_id,
            )
            if (live == 0L) throw ApiError("not_in_line", "That buyer is not in line anymore.")
            val thread_id = ensure_thread(db, item_id, buyer_id, seller_id)
            add_system_message(db, thread_id, seller_id, message)
            line_info(db, item_id, seller_id)
        }
    }

    private fun leave_line(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        val item_id = number(request, "item_id")
        return transaction(db) {
            val seq = db.rawQuery(
                "SELECT seq FROM line_entries WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn') LIMIT 1",
                arrayOf(item_id.toString(), user_id.toString()),
            ).use { if (it.moveToFirst()) it.getLong(0) else null }
                ?: throw ApiError("not_in_line", "You are not in line for this item.")
            db.execSQL(
                "UPDATE line_entries SET status = 'left', updated_at = ? WHERE seq = ?",
                arrayOf<Any>(now(), seq),
            )
            advance(db, item_id)
            JSONObject().put("line", line_info(db, item_id, user_id))
        }
    }

    private fun my_lines(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        advance_all(db)
        val rows = ArrayList<JSONObject>()
        val ids = ArrayList<Long>()
        db.rawQuery(
            "SELECT seq, listing_id, status, joined_at, turn_at, turn_until FROM line_entries WHERE user_id = ? AND status IN ('waiting', 'turn', 'availed') ORDER BY joined_at ASC, seq ASC",
            arrayOf(user_id.toString()),
        ).use {
            while (it.moveToNext()) {
                val entry = entry_json(it)
                entry.put(
                    "position",
                    if (entry.getString("status") == "availed") {
                        JSONObject.NULL
                    } else {
                        position_of(db, entry.getLong("item_id"), entry.getLong("id"))
                    },
                )
                rows.add(entry)
                ids.add(entry.getLong("item_id"))
            }
        }
        val entries = JSONArray()
        for (i in rows.indices) {
            val item = load_item(db, ids[i], user_id) ?: continue
            entries.put(rows[i].put("item", item))
        }
        return JSONObject().put("entries", entries)
    }

    private fun first_waiting(db: SQLiteDatabase, listing_id: Long, user_id: Long): Pair<Long, String>? =
        db.rawQuery(
            "SELECT seq, status FROM line_entries WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn') ORDER BY seq ASC LIMIT 1",
            arrayOf(listing_id.toString(), user_id.toString()),
        ).use { if (it.moveToFirst()) Pair(it.getLong(0), it.getString(1)) else null }

    private fun ensure_thread(db: SQLiteDatabase, listing_id: Long, buyer_id: Long, seller_id: Long): Long {
        val found = db.rawQuery(
            "SELECT id FROM threads WHERE listing_id = ? AND buyer_id = ? LIMIT 1",
            arrayOf(listing_id.toString(), buyer_id.toString()),
        ).use { if (it.moveToFirst()) it.getLong(0) else null }
        if (found != null) return found
        val stamp = now()
        val values = android.content.ContentValues()
        values.put("listing_id", listing_id)
        values.put("buyer_id", buyer_id)
        values.put("seller_id", seller_id)
        values.put("created_at", stamp)
        values.put("last_message", "")
        values.put("last_at", stamp)
        values.put("buyer_unread", 0)
        values.put("seller_unread", 0)
        return db.insertOrThrow("threads", null, values)
    }

    private fun add_system_message(db: SQLiteDatabase, thread_id: Long, sender_id: Long, body: String) {
        val stamp = now()
        val values = android.content.ContentValues()
        values.put("thread_id", thread_id)
        values.put("sender_id", sender_id)
        values.put("body", body)
        values.putNull("photo")
        values.put("created_at", stamp)
        db.insertOrThrow("messages", null, values)
        val buyer_id = scalar(db, "SELECT buyer_id FROM threads WHERE id = ?", thread_id)
        val unread_column = if (sender_id == buyer_id) "seller_unread" else "buyer_unread"
        db.execSQL(
            "UPDATE threads SET last_message = ?, last_at = ?, $unread_column = $unread_column + 1 WHERE id = ?",
            arrayOf<Any>(body, stamp, thread_id),
        )
    }

    private fun serve_checks(db: SQLiteDatabase, seller_id: Long, item_id: Long, buyer_id: Long): Pair<Long, Long> {
        advance(db, item_id)
        val owner = scalar(db, "SELECT seller_id FROM listings WHERE id = ?", item_id)
        if (owner != seller_id) throw ApiError("forbidden", "You are not the seller of this item.")
        val item_status = db.rawQuery("SELECT status FROM listings WHERE id = ?", arrayOf(item_id.toString()))
            .use { if (it.moveToFirst()) it.getString(0) else "gone" }
        if (item_status != "active") throw ApiError("item_unavailable", "This item is no longer available.")
        val front = db.rawQuery(
            "SELECT user_id FROM line_entries WHERE listing_id = ? AND status IN ('waiting', 'turn') ORDER BY seq ASC LIMIT 1",
            arrayOf(item_id.toString()),
        ).use { if (it.moveToFirst()) it.getLong(0) else null }
        if (front == null || front != buyer_id) {
            throw ApiError("not_first", "Only the first buyer in line can be served.")
        }
        val live = scalar(
            db,
            "SELECT COUNT(*) FROM line_entries WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn')",
            item_id,
            buyer_id,
        )
        if (live == 0L) throw ApiError("not_in_line", "That buyer is not in line anymore.")
        return Pair(item_id, buyer_id)
    }

    private fun approve_buyer(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val seller_id = authorize(db, text(request, "token"), true)
        val item_id = number(request, "item_id")
        val buyer_id = number(request, "buyer_id")
        val message = text(request, "message").trim()
        return transaction(db) {
            serve_checks(db, seller_id, item_id, buyer_id)
            val reserved = scalar(
                db,
                "SELECT COUNT(*) FROM orders WHERE listing_id = ? AND buyer_id != ? AND status IN ('pending', 'paid')",
                item_id,
                buyer_id,
            )
            if (reserved > 0) {
                throw ApiError("item_unavailable", "This item is reserved by another buyer. Cancel that order first.")
            }
            val item = load_item(db, item_id, seller_id)
            val block = if (item == null) null else avail_block(db, buyer_id, item)
            if (block != null) throw ApiError("item_unavailable", block)
            val stamp = now()
            val order = db.rawQuery(
                "SELECT id, status FROM orders WHERE listing_id = ? AND buyer_id = ?",
                arrayOf(item_id.toString(), buyer_id.toString()),
            ).use { if (it.moveToFirst()) Pair(it.getLong(0), it.getString(1)) else null }
            if (order == null) {
                val values = android.content.ContentValues()
                values.put("listing_id", item_id)
                values.put("buyer_id", buyer_id)
                values.put("status", "pending")
                values.put("created_at", stamp)
                values.put("updated_at", stamp)
                db.insertOrThrow("orders", null, values)
            } else if (order.second == "cancelled") {
                db.execSQL(
                    "UPDATE orders SET status = 'pending', updated_at = ? WHERE id = ?",
                    arrayOf<Any>(stamp, order.first),
                )
            }
            db.execSQL(
                "UPDATE line_entries SET status = 'availed', updated_at = ? WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn')",
                arrayOf<Any>(stamp, item_id, buyer_id),
            )
            val thread_id = ensure_thread(db, item_id, buyer_id, seller_id)
            val body = message.ifEmpty { "Your turn is approved. Please proceed to payment." }
            add_system_message(db, thread_id, seller_id, body)
            line_info(db, item_id, seller_id)
        }
    }

    private fun reject_buyer(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val seller_id = authorize(db, text(request, "token"), true)
        val item_id = number(request, "item_id")
        val buyer_id = number(request, "buyer_id")
        val message = text(request, "message").trim()
        return transaction(db) {
            serve_checks(db, seller_id, item_id, buyer_id)
            val stamp = now()
            db.execSQL(
                "UPDATE line_entries SET status = 'rejected', updated_at = ? WHERE listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn')",
                arrayOf<Any>(stamp, item_id, buyer_id),
            )
            val thread_id = ensure_thread(db, item_id, buyer_id, seller_id)
            val body = message.ifEmpty { "Your turn was not approved this time. The line has moved on." }
            add_system_message(db, thread_id, seller_id, body)
            advance(db, item_id)
            line_info(db, item_id, seller_id)
        }
    }

    private fun owner_lines(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val user_id = authorize(db, text(request, "token"), true)
        advance_all(db)
        val ids = ArrayList<Long>()
        db.rawQuery(
            "SELECT id FROM listings WHERE seller_id = ? AND status = 'active' ORDER BY created_at DESC, id DESC LIMIT 100",
            arrayOf(user_id.toString()),
        ).use { while (it.moveToNext()) ids.add(it.getLong(0)) }
        val lines = JSONArray()
        for (id in ids) {
            val item = load_item(db, id, user_id) ?: continue
            val entries = JSONArray()
            db.rawQuery(
                "SELECT e.seq, e.listing_id, e.status, e.joined_at, e.turn_at, e.turn_until, e.message, e.offer, e.user_id, u.full_name AS person_name, u.avatar AS person_avatar FROM line_entries e JOIN users u ON u.id = e.user_id WHERE e.listing_id = ? AND e.status IN ('waiting', 'turn', 'availed') ORDER BY e.seq ASC",
                arrayOf(id.toString()),
            ).use {
                while (it.moveToNext()) {
                    val entry = entry_json(it)
                        .put("person_name", it.getString(it.getColumnIndexOrThrow("person_name")))
                        .put("message", it.getString(it.getColumnIndexOrThrow("message")) ?: "")
                        .put("offer", it.getLong(it.getColumnIndexOrThrow("offer")))
                    val person_avatar_index = it.getColumnIndexOrThrow("person_avatar")
                    val person_avatar = if (it.isNull(person_avatar_index)) null else it.getString(person_avatar_index)
                    entry.put("person_id", it.getLong(it.getColumnIndexOrThrow("user_id")))
                    val person_photo = person_avatar?.let { name -> photo_file(name) }
                    entry.put("person_avatar", person_avatar ?: JSONObject.NULL)
                    entry.put("has_avatar", person_photo != null && person_photo.exists())
                    entry.put(
                        "position",
                        if (entry.getString("status") == "availed") {
                            JSONObject.NULL
                        } else {
                            position_of(db, id, entry.getLong("id"))
                        },
                    )
                    entries.put(entry)
                }
            }
            val reserved_name = db.rawQuery(
                "SELECT u.full_name FROM orders o JOIN users u ON u.id = o.buyer_id WHERE o.listing_id = ? AND o.status IN ('pending', 'paid') ORDER BY o.updated_at DESC LIMIT 1",
                arrayOf(id.toString()),
            ).use { if (it.moveToFirst()) it.getString(0) else null }
            lines.put(
                JSONObject()
                    .put("item", item)
                    .put("reserved_name", reserved_name ?: JSONObject.NULL)
                    .put("entries", entries),
            )
        }
        return JSONObject().put("lines", lines)
    }

    private val collector_columns = """
        u.id, u.full_name, u.created_at AS member_since,
        (SELECT COUNT(*) FROM listings l WHERE l.seller_id = u.id AND l.status != 'sold') AS filled_cells,
        (SELECT COUNT(*) FROM listings l WHERE l.seller_id = u.id AND l.status = 'collected') AS collected,
        (SELECT COUNT(*) FROM listings l WHERE l.seller_id = u.id AND l.status = 'active') AS listed,
        (SELECT COUNT(*) FROM listings l WHERE l.seller_id = u.id AND l.status = 'sold') AS sold,
        (SELECT COUNT(*) FROM listings l WHERE l.seller_id = u.id AND l.status != 'sold' AND l.is_rare = 1) AS rare
    """

    private fun collector_json(c: Cursor, viewer_id: Long): JSONObject {
        fun col(name: String) = c.getColumnIndexOrThrow(name)
        val id = c.getLong(col("id"))
        return JSONObject()
            .put("id", id)
            .put("full_name", c.getString(col("full_name")))
            .put("is_me", id == viewer_id)
            .put("filled_cells", c.getInt(col("filled_cells")))
            .put("total_cells", slot_cells.sum())
            .put("collected", c.getInt(col("collected")))
            .put("listed", c.getInt(col("listed")))
            .put("sold", c.getInt(col("sold")))
            .put("rare", c.getInt(col("rare")))
            .put("member_since", c.getLong(col("member_since")))
    }

    private fun slot_summary_json(slot_index: Int, filled: Int, listed: Int): JSONObject =
        JSONObject()
            .put("slot_index", slot_index)
            .put("denomination", slot_labels[slot_index])
            .put("cell_count", slot_cells[slot_index])
            .put("filled", filled)
            .put("listed", listed)

    private fun list_collectors(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val viewer_id = authorize(db, text(request, "token"), true)
        val limit = (if (request.has("limit") && !request.isNull("limit")) request.optInt("limit", 10) else 10)
            .coerceIn(1, 50)
        val offset = (if (request.has("offset") && !request.isNull("offset")) request.optInt("offset", 0) else 0)
            .coerceAtLeast(0)
        val query = text(request, "query").trim()
        val args = ArrayList<String>()
        val where = if (query.isNotEmpty()) {
            args.add(like_pattern(query))
            "WHERE LOWER(u.full_name) LIKE LOWER(?) ESCAPE '\\'"
        } else {
            ""
        }
        val arg_array = args.toTypedArray()
        val total = db.rawQuery("SELECT COUNT(*) FROM users u $where", arg_array).use {
            if (it.moveToFirst()) it.getLong(0) else 0L
        }
        val collectors = JSONArray()
        db.rawQuery(
            "SELECT $collector_columns FROM users u $where ORDER BY LOWER(u.full_name) ASC, u.id ASC LIMIT $limit OFFSET $offset",
            arg_array,
        ).use { while (it.moveToNext()) collectors.put(collector_json(it, viewer_id)) }
        return JSONObject().put("collectors", collectors).put("total", total)
    }

    private fun get_collection(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val viewer_id = authorize(db, text(request, "token"), true)
        val owner_id = number(request, "user_id")
        val collector = db.rawQuery(
            "SELECT $collector_columns FROM users u WHERE u.id = ?",
            arrayOf(owner_id.toString()),
        ).use {
            if (!it.moveToFirst()) null else collector_json(it, viewer_id)
        } ?: throw ApiError("not_found", "That collector was not found.")
        val filled_counts = IntArray(slot_labels.size)
        val listed_counts = IntArray(slot_labels.size)
        db.rawQuery(
            "SELECT slot_index, COUNT(*) AS filled, SUM(CASE WHEN status = 'active' THEN 1 ELSE 0 END) AS listed FROM listings WHERE seller_id = ? AND status != 'sold' GROUP BY slot_index",
            arrayOf(owner_id.toString()),
        ).use {
            while (it.moveToNext()) {
                val idx = it.getInt(0)
                if (idx in slot_labels.indices) {
                    filled_counts[idx] = it.getInt(1)
                    listed_counts[idx] = it.getInt(2)
                }
            }
        }
        val slots = JSONArray()
        for (i in slot_labels.indices) {
            slots.put(slot_summary_json(i, filled_counts[i], listed_counts[i]))
        }
        return JSONObject().put("collector", collector).put("slots", slots)
    }

    private fun get_slot(db: SQLiteDatabase, request: JSONObject): JSONObject {
        val viewer_id = authorize(db, text(request, "token"), true)
        val owner_id = number(request, "user_id")
        val raw_slot = number(request, "slot_index")
        if (raw_slot < 0 || raw_slot >= slot_labels.size) {
            throw ApiError("bad_request", "That slot does not exist.")
        }
        val slot_index = raw_slot.toInt()
        if (scalar(db, "SELECT COUNT(*) FROM users WHERE id = ?", owner_id) == 0L) {
            throw ApiError("not_found", "That collector was not found.")
        }
        advance_all(db)
        val items_by_cell = HashMap<Int, JSONObject>()
        var listed = 0
        db.rawQuery(
            "SELECT $item_columns FROM listings l JOIN users u ON u.id = l.seller_id WHERE l.seller_id = ? AND l.slot_index = ? AND l.status != 'sold' ORDER BY l.series_index ASC, l.id ASC",
            arrayOf(owner_id.toString(), slot_index.toString()),
        ).use {
            while (it.moveToNext()) {
                val item = item_json(it, viewer_id)
                val cell = item.getInt("cell_index")
                if (cell in 0 until slot_cells[slot_index] && !items_by_cell.containsKey(cell)) {
                    items_by_cell[cell] = item
                    if (item.getString("status") == "active") listed++
                }
            }
        }
        val cells = JSONArray()
        for (c in 0 until slot_cells[slot_index]) {
            val item = items_by_cell[c]
            cells.put(
                JSONObject()
                    .put("cell_index", c)
                    .put("label", item?.optString("series", "") ?: "")
                    .put("item", item ?: JSONObject.NULL),
            )
        }
        val slot = slot_summary_json(slot_index, items_by_cell.size, listed)
        return JSONObject().put("slot", slot).put("cells", cells)
    }

    companion object {
        private const val SESSION_MILLIS = 30L * 24 * 3600 * 1000
        private const val TURN_MILLIS = 24L * 3600 * 1000
        private const val LOCK_MILLIS = 60L * 1000
        private const val MAX_FAILS = 5L
    }
}
