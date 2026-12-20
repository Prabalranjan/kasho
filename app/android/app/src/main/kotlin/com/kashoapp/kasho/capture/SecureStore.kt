package com.kashoapp.kasho.capture

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * AES-256-GCM with a key that never leaves the Android Keystore
 * (ADR-0012 section 2). Each record is encrypted separately with its own IV.
 */
object CaptureCrypto {
    private const val ALIAS = "kasho_capture_queue_v1"
    private const val KEYSTORE = "AndroidKeyStore"
    private const val TRANSFORM = "AES/GCM/NoPadding"
    private const val IV_BYTES = 12
    private const val TAG_BITS = 128

    /** Cached after the first Keystore lookup; cleared by [deleteKey]. */
    @Volatile
    private var cached: SecretKey? = null

    @Synchronized
    private fun key(): SecretKey {
        cached?.let { return it }
        val store = KeyStore.getInstance(KEYSTORE).apply { load(null) }
        val key = (store.getKey(ALIAS, null) as? SecretKey) ?: run {
            val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE)
            generator.init(
                KeyGenParameterSpec.Builder(
                    ALIAS,
                    KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
                )
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setKeySize(256)
                    .build(),
            )
            generator.generateKey()
        }
        cached = key
        return key
    }

    fun encrypt(plain: String): String {
        val cipher = Cipher.getInstance(TRANSFORM)
        cipher.init(Cipher.ENCRYPT_MODE, key())
        val sealed = cipher.iv + cipher.doFinal(plain.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(sealed, Base64.NO_WRAP)
    }

    /** Null when the record can't be read (e.g. the key was erased). */
    fun decrypt(record: String): String? = try {
        val sealed = Base64.decode(record, Base64.NO_WRAP)
        val cipher = Cipher.getInstance(TRANSFORM)
        cipher.init(
            Cipher.DECRYPT_MODE,
            key(),
            GCMParameterSpec(TAG_BITS, sealed, 0, IV_BYTES),
        )
        String(cipher.doFinal(sealed, IV_BYTES, sealed.size - IV_BYTES), Charsets.UTF_8)
    } catch (e: Exception) {
        null
    }

    @Synchronized
    fun deleteKey() {
        cached = null
        try {
            KeyStore.getInstance(KEYSTORE).apply { load(null) }.deleteEntry(ALIAS)
        } catch (e: Exception) {
            // Nothing to delete.
        }
    }
}

/**
 * A small encrypted list of JSON records in app-private storage
 * (`files/capture/<name>`), one encrypted record per line, each line ended
 * by a newline.
 *
 * Adding a record encrypts and appends that one line; the file is rewritten
 * only when records are removed (Dart acknowledged them) or when it has
 * grown past its limit. The `dedupKey`s of the records on disk are kept in
 * memory (read once per process), so a new record is checked without
 * decrypting the file. Records older than the age limit are dropped when
 * read and on every rewrite.
 */
class SecureStore(
    context: Context,
    private val name: String,
    private val maxItems: Int,
    private val maxAgeMs: Long,
) {
    private val file = File(File(context.filesDir, "capture").apply { mkdirs() }, name)

    fun readAll(): List<JSONObject> = synchronized(LOCK) { load() }

    /** Appends [item] unless an item with the same `dedupKey` is stored. */
    fun append(item: JSONObject) = synchronized(LOCK) {
        val keys = keys()
        val key = item.optString("dedupKey")
        if (key.isNotEmpty() && keys.contains(key)) return@synchronized
        val line = CaptureCrypto.encrypt(item.toString())
        val separator = if (endsWithoutNewline()) "\n" else ""
        file.appendText("$separator$line\n")
        keys.add(key)
        COUNTS[name] = (COUNTS[name] ?: 0) + 1
        // Compact now and then, not on every alert.
        if ((COUNTS[name] ?: 0) > maxItems + COMPACT_SLACK) save(load())
    }

    fun remove(ids: Set<String>) = synchronized(LOCK) {
        save(load().filterNot { ids.contains(it.optString("id")) })
    }

    fun clear() = synchronized(LOCK) {
        file.delete()
        KEYS.remove(name)
        COUNTS.remove(name)
        Unit
    }

    /** The dedup keys on disk, read from the file once per process. */
    private fun keys(): MutableSet<String> =
        KEYS[name] ?: run {
            val loaded = load()
            COUNTS[name] = loaded.size
            loaded.map { it.optString("dedupKey") }.toMutableSet().also { KEYS[name] = it }
        }

    private fun endsWithoutNewline(): Boolean {
        if (!file.exists() || file.length() == 0L) return false
        RandomAccessFile(file, "r").use {
            it.seek(file.length() - 1)
            return it.read() != '\n'.code
        }
    }

    private fun load(): List<JSONObject> {
        if (!file.exists()) return emptyList()
        val cutoff = System.currentTimeMillis() - maxAgeMs
        return file.readLines()
            .filter { it.isNotBlank() }
            .mapNotNull { line -> CaptureCrypto.decrypt(line)?.let { parse(it) } }
            .filter { it.optLong("postedAt") >= cutoff }
            .sortedBy { it.optLong("postedAt") }
    }

    private fun parse(json: String): JSONObject? = try {
        JSONObject(json)
    } catch (e: Exception) {
        null
    }

    private fun save(items: List<JSONObject>) {
        val kept = items.takeLast(maxItems)
        KEYS[name] = kept.map { it.optString("dedupKey") }.toMutableSet()
        COUNTS[name] = kept.size
        if (kept.isEmpty()) {
            file.delete()
            return
        }
        val tmp = File(file.parentFile, "${file.name}.tmp")
        tmp.writeText(kept.joinToString("") { CaptureCrypto.encrypt(it.toString()) + "\n" })
        if (!tmp.renameTo(file)) {
            file.delete()
            tmp.renameTo(file)
        }
    }

    companion object {
        /** One lock for every store: the listener and the channel share files. */
        private val LOCK = Any()
        private const val DAY_MS = 24L * 60 * 60 * 1000

        /** Records allowed past the limit before a compacting rewrite. */
        private const val COMPACT_SLACK = 100

        /** Per file: dedup keys and record count on disk (guarded by LOCK). */
        private val KEYS = HashMap<String, MutableSet<String>>()
        private val COUNTS = HashMap<String, Int>()

        /** Notifications waiting for Dart. */
        fun queue(context: Context) =
            SecureStore(context.applicationContext, "queue", 1000, 30 * DAY_MS)

        /** Developer Sample inbox (raw text, 7 days). */
        fun inbox(context: Context) =
            SecureStore(context.applicationContext, "sample_inbox", 300, 7 * DAY_MS)
    }
}
