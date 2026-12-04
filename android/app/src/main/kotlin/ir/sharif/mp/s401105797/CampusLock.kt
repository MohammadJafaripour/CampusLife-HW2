package ir.sharif.mp.s401105797

import android.app.Activity
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.Executor
import javax.crypto.KeyGenerator
import javax.crypto.Mac

internal class CampusLock(private val activity: Activity) {
    private val prefs by lazy { activity.getSharedPreferences("campuslife-lock", Context.MODE_PRIVATE) }
    private val enabled get() = prefs.contains("verifier")
    private val biometricEnabled get() = enabled && prefs.getBoolean("biometric", false)
    private var prompt: CancellationSignal? = null

    fun handle(call: MethodCall, result: MethodChannel.Result): Boolean {
        if (call.method !in METHODS) return false
        try {
            when (call.method) {
                "lockState" -> result.success(mapOf(
                    "enabled" to enabled,
                    "biometric" to biometricEnabled,
                    "supported" to supportsBiometrics()
                ))
                "verifyPin" -> result.success(verify(call.argument<String>("pin").orEmpty()))
                "configurePin" -> {
                    val current = call.argument<String>("current").orEmpty()
                    val next = call.argument<String>("next")
                    val verification = if (enabled) verify(current) else "ok"
                    if (verification == "ok") changePin(next)
                    result.success(verification)
                }
                "configureBiometrics" -> {
                    val next = call.argument<Boolean>("active") == true
                    val verification = verify(call.argument<String>("pin").orEmpty())
                    if (verification == "ok" && next && !supportsBiometrics()) {
                        result.success("unsupported")
                    } else {
                        if (verification == "ok") prefs.edit().putBoolean("biometric", next).commit()
                        result.success(verification)
                    }
                }
                "verifyBiometric" -> authenticate(result, call.argument<String>("title").orEmpty(), call.argument<String>("cancel").orEmpty())
            }
        } catch (error: Exception) {
            result.error("lock", "Could not use the local lock.", null)
        }
        return true
    }

    private fun verifier(pin: String, salt: ByteArray, create: Boolean): ByteArray {
        val vault = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val key = vault.getKey(ALIAS, null) ?: run {
            check(create) { "Verifier key is unavailable." }
            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore").apply {
                init(KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY)
                    .setDigests(KeyProperties.DIGEST_SHA256).build())
            }.generateKey()
        }
        return Mac.getInstance("HmacSHA256").apply {
            init(key)
            update(salt)
        }.doFinal(pin.toByteArray(Charsets.UTF_8))
    }

    private fun changePin(next: String?) {
        if (next == null) {
            check(prefs.edit().clear().commit())
            KeyStore.getInstance("AndroidKeyStore").apply {
                load(null)
                deleteEntry(ALIAS)
            }
            return
        }
        require(next.matches(Regex("[0-9]{4}")))
        val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val digest = verifier(next, salt, true)
        check(prefs.edit().putString("salt", Base64.encodeToString(salt, Base64.NO_WRAP))
            .putString("verifier", Base64.encodeToString(digest, Base64.NO_WRAP))
            .remove("failures").remove("retryAt").commit())
    }

    private fun verify(pin: String): String {
        if (!enabled) return "wrong"
        val now = System.currentTimeMillis()
        if (prefs.getLong("retryAt", 0) > now) return "wait"

        val salt = Base64.decode(checkNotNull(prefs.getString("salt", null)), Base64.NO_WRAP)
        val expected = Base64.decode(checkNotNull(prefs.getString("verifier", null)), Base64.NO_WRAP)
        val valid = pin.matches(Regex("[0-9]{4}")) && MessageDigest.isEqual(expected, verifier(pin, salt, false))
        if (valid) {
            prefs.edit().remove("failures").remove("retryAt").commit()
            return "ok"
        }
        val attempts = prefs.getInt("failures", 0) + 1
        if (attempts >= 5) {
            prefs.edit().putInt("failures", 0).putLong("retryAt", now + 30_000).commit()
            return "wait"
        }
        prefs.edit().putInt("failures", attempts).commit()
        return "wrong"
    }

    @Suppress("DEPRECATION")
    private fun supportsBiometrics(): Boolean = when {
        Build.VERSION.SDK_INT >= 30 ->
            activity.getSystemService(BiometricManager::class.java)
                .canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) == BiometricManager.BIOMETRIC_SUCCESS
        Build.VERSION.SDK_INT >= 29 ->
            activity.getSystemService(BiometricManager::class.java).canAuthenticate() == BiometricManager.BIOMETRIC_SUCCESS
        Build.VERSION.SDK_INT >= 28 ->
            activity.getSystemService(FingerprintManager::class.java)?.hasEnrolledFingerprints() == true
        else -> false
    }

    private fun authenticate(result: MethodChannel.Result, title: String, cancel: String) {
        if (Build.VERSION.SDK_INT < 28 || !biometricEnabled || !supportsBiometrics() || prompt != null) {
            result.success(false)
            return
        }
        val executor = Executor { activity.runOnUiThread(it) }
        val signal = CancellationSignal()
        prompt = signal
        fun complete(valid: Boolean) {
            if (prompt !== signal) return
            prompt = null
            if (valid) prefs.edit().remove("failures").remove("retryAt").commit()
            result.success(valid)
        }
        try {
            val builder = BiometricPrompt.Builder(activity)
                .setTitle(title)
                .setNegativeButton(cancel, executor) { _, _ -> complete(false) }
            if (Build.VERSION.SDK_INT >= 30) builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
            builder.build().authenticate(signal, executor, object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(authentication: BiometricPrompt.AuthenticationResult?) = complete(true)
                override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) = complete(false)
            })
        } catch (error: Exception) {
            prompt = null
            throw error
        }
    }

    private companion object {
        const val ALIAS = "campuslife-local-pin"
        val METHODS = setOf("lockState", "verifyPin", "configurePin", "configureBiometrics", "verifyBiometric")
    }
}
