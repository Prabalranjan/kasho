package com.kashoapp.kasho.security

import android.content.Context
import androidx.credentials.CreatePasswordRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.GetPasswordOption
import androidx.credentials.PasswordCredential
import androidx.credentials.CreateCredentialResponse
import androidx.credentials.exceptions.CreateCredentialException
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.fragment.app.FragmentActivity
import com.kashoapp.kasho.capture.CaptureCrypto
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * The passwordless backup key (phase-1e WP 1e-05, ADR-0015). Behind
 * lib/platform/backup_key_bridge.dart.
 *
 * The random backup secret goes to Google Password Manager as a password
 * credential (Credential Manager), which stores it end-to-end encrypted and
 * syncs it to the user's other phones. A copy is cached on this phone,
 * encrypted with the Keystore key, so later backups need no prompt.
 *
 * The secret is never logged, and no failure message carries it.
 */
class BackupKeyChannel(private val activity: FragmentActivity) : MethodChannel.MethodCallHandler {
    private val appContext: Context = activity.applicationContext
    private val cacheFile get() = File(appContext.filesDir, CACHE_FILE)

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "cached" -> result.success(readCache())
            "cache" -> {
                val secret = call.arguments as? String
                if (secret.isNullOrEmpty()) {
                    result.error("bad_args", "No secret", null)
                } else try {
                    cacheFile.writeText(CaptureCrypto.encrypt(secret))
                    result.success(null)
                } catch (e: Exception) {
                    result.error("cache_failed", e.javaClass.simpleName, null)
                }
            }
            "clearCache" -> {
                cacheFile.delete()
                result.success(null)
            }
            "saveCredential" -> {
                val secret = call.arguments as? String
                if (secret.isNullOrEmpty()) result.success(false) else save(secret, result)
            }
            "getCredential" -> fetch(result)
            else -> result.notImplemented()
        }
    }

    private fun readCache(): String? = try {
        if (cacheFile.exists()) CaptureCrypto.decrypt(cacheFile.readText()) else null
    } catch (e: Exception) {
        null
    }

    /** True once saved; false when unavailable or the user declined. */
    private fun save(secret: String, result: MethodChannel.Result) {
        try {
            CredentialManager.create(activity).createCredentialAsync(
                activity,
                CreatePasswordRequest(id = CREDENTIAL_ID, password = secret),
                null,
                activity.mainExecutor,
                object : CredentialManagerCallback<CreateCredentialResponse, CreateCredentialException> {
                    override fun onResult(response: CreateCredentialResponse) = result.success(true)
                    override fun onError(e: CreateCredentialException) = result.success(false)
                },
            )
        } catch (e: Exception) {
            result.success(false)
        }
    }

    /** `["found", secret]`, `["none"]` or `["cancelled"]`. */
    private fun fetch(result: MethodChannel.Result) {
        try {
            CredentialManager.create(activity).getCredentialAsync(
                activity,
                GetCredentialRequest(listOf(GetPasswordOption())),
                null,
                activity.mainExecutor,
                object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                    override fun onResult(response: GetCredentialResponse) {
                        val credential = response.credential
                        val secret = (credential as? PasswordCredential)?.password
                        result.success(if (secret == null) listOf("none") else listOf("found", secret))
                    }

                    override fun onError(e: GetCredentialException) = result.success(
                        listOf(if (e is GetCredentialCancellationException) "cancelled" else "none"),
                    )
                },
            )
        } catch (e: Exception) {
            result.success(listOf("none"))
        }
    }

    companion object {
        const val NAME = "com.kashoapp.kasho/backup_key"
        private const val CREDENTIAL_ID = "Kasho backup"
        private const val CACHE_FILE = "backup_key.enc"
    }
}
