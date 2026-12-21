package com.rosan.dhizuku.ui.activity

import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Process
import androidx.biometric.BiometricPrompt
import androidx.lifecycle.lifecycleScope
import com.rosan.dhizuku.aidl.IDhizukuRequestPermissionListener
import com.rosan.dhizuku.data.common.util.getPackageInfoForUid
import com.rosan.dhizuku.data.common.util.BiometricAuth
import com.rosan.dhizuku.data.common.util.signature
import com.rosan.dhizuku.data.settings.model.room.entity.AppEntity
import com.rosan.dhizuku.data.settings.repo.AppRepo
import com.rosan.dhizuku.data.settings.repo.SettingsRepo
import com.rosan.dhizuku.shared.DhizukuVariables
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.koin.core.component.KoinComponent
import org.koin.core.component.inject

class RequestPermissionActivity : FlutterFragmentActivity(), KoinComponent {
    companion object {
        const val UID_ERR = -1
        const val AUTO_DENY_SECONDS = 15
        private const val AUTHENTICATION_TIMEOUT_MS = 20_000L
    }

    private val appRepo by inject<AppRepo>()
    private val settingsRepo by inject<SettingsRepo>()
    private val persistScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var uid = UID_ERR
    private var signature = ""
    private var requestPackageName = ""
    private var appLabel = ""
    private var listener: IDhizukuRequestPermissionListener? = null
    private var allowApi = false
    private var responseGiven = false
    private var persisted = false
    private var requestGeneration = 0L
    private var flutterBridge: DhizukuFlutterBridge? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var authenticating = false
    private var authenticationPrompt: BiometricPrompt? = null
    private var authenticationTimeout: Runnable? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterBridge = DhizukuFlutterBridge(this).also { it.attach(flutterEngine) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        val parsed = parseAndVerifyRequest(intent, isNewIntent = false)
        super.onCreate(savedInstanceState)
        if (parsed == null) {
            respondPermission(false)
            return
        }
        applyParsedRequest(parsed)
        evaluateRequest()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val parsed = parseAndVerifyRequest(intent, isNewIntent = true)
        if (parsed == null) {
            return
        }
        setIntent(intent)
        cancelAuthentication()
        if (!responseGiven) resolvePermission(false, closeActivity = false)
        responseGiven = false
        persisted = false
        requestGeneration++
        applyParsedRequest(parsed)
        flutterBridge?.notifyPermissionRequest(permissionInitialData())
        evaluateRequest()
    }

    override fun onPause() {
        super.onPause()
        if (!authenticating) respondPermission(false)
    }

    fun permissionInitialData(): Map<String, Any?> = mapOf(
        "screen" to "permission",
        "request" to mapOf(
            "uid" to uid,
            "packageName" to requestPackageName,
            "label" to appLabel,
            "icon" to runCatching {
                iconBytes(packageManager.getApplicationIcon(requestPackageName))
            }.getOrNull(),
            "requestId" to requestGeneration,
            "seconds" to AUTO_DENY_SECONDS
        )
    )

    fun respondPermission(allow: Boolean) {
        if (!allow || !settingsRepo.isBiometricEnabled) {
            resolvePermission(allow, closeActivity = true)
            return
        }
        if (responseGiven || authenticating) return
        authenticating = true
        val generation = requestGeneration
        val timeout = Runnable {
            if (generation == requestGeneration && !responseGiven) {
                authenticationPrompt?.cancelAuthentication()
                completeAuthentication(false)
            }
        }
        authenticationTimeout = timeout
        mainHandler.postDelayed(timeout, AUTHENTICATION_TIMEOUT_MS)
        authenticationPrompt = BiometricAuth.prompt(this) { authenticated ->
            if (generation == requestGeneration && !responseGiven) {
                completeAuthentication(authenticated)
            }
        }
    }

    private fun completeAuthentication(authenticated: Boolean) {
        authenticationTimeout?.let(mainHandler::removeCallbacks)
        authenticationTimeout = null
        authenticationPrompt = null
        authenticating = false
        resolvePermission(authenticated, closeActivity = true)
    }

    private fun cancelAuthentication() {
        authenticationTimeout?.let(mainHandler::removeCallbacks)
        authenticationTimeout = null
        authenticationPrompt?.cancelAuthentication()
        authenticationPrompt = null
        authenticating = false
    }

    override fun onDestroy() {
        cancelAuthentication()
        super.onDestroy()
    }

    override fun finish() {
        if (!responseGiven) {
            responseGiven = true
            allowApi = false
        }
        persistResponse()
        super.finish()
    }

    private fun resolvePermission(allow: Boolean, closeActivity: Boolean) {
        if (responseGiven) return
        responseGiven = true
        allowApi = allow
        persistResponse()
        if (closeActivity) super.finish()
    }

    private fun persistResponse() {
        if (persisted) return
        persisted = true
        val requestUid = uid
        val requestListener = listener
        val requestAllowed = allowApi
        val requestSignature = signature
        persistScope.launch {
            var result = PackageManager.PERMISSION_DENIED
            try {
                if (requestUid != UID_ERR) {
                    val actualSignature = packageManager.getPackageInfoForUid(requestUid)?.signature
                    if (actualSignature != null && actualSignature == requestSignature) {
                        val saved = appRepo.upsertByUID(requestUid) { entity ->
                            val effectiveAllow = requestAllowed && entity?.blocked != true
                            entity?.copy(signature = actualSignature, allowApi = effectiveAllow)
                                ?: AppEntity(uid = requestUid, signature = actualSignature, allowApi = effectiveAllow)
                        }
                        if (saved.allowApi && !saved.blocked) {
                            result = PackageManager.PERMISSION_GRANTED
                        }
                    }
                }
            } finally {
                runCatching { requestListener?.onRequestPermission(result) }
            }
        }
    }

    private fun evaluateRequest() {
        val generation = requestGeneration
        val requestUid = uid
        val requestSignature = signature
        lifecycleScope.launch {
            val decision = withContext(Dispatchers.IO) {
                if (!settingsRepo.isDhizukuEnabled) false
                else {
                    val entity = appRepo.findByUID(requestUid)
                    when {
                        settingsRepo.isWhitelistMode && (entity == null || !entity.allowApi) -> false
                        entity?.blocked == true -> false
                        entity?.allowApi == true && entity.signature == requestSignature -> true
                        else -> null
                    }
                }
            }
            if (generation == requestGeneration && !responseGiven && decision != null) {
                resolvePermission(decision, closeActivity = true)
            }
        }
    }

    private data class ParsedRequest(
        val uid: Int,
        val packageName: String,
        val signature: String,
        val appLabel: String,
        val listener: IDhizukuRequestPermissionListener
    )

    private fun applyParsedRequest(parsed: ParsedRequest) {
        uid = parsed.uid
        requestPackageName = parsed.packageName
        signature = parsed.signature
        appLabel = parsed.appLabel
        listener = parsed.listener
    }

    private fun denyDetachedListener(requestListener: IDhizukuRequestPermissionListener?) {
        if (requestListener == null) return
        persistScope.launch {
            runCatching { requestListener.onRequestPermission(PackageManager.PERMISSION_DENIED) }
        }
    }

    private fun parseAndVerifyRequest(intent: Intent?, isNewIntent: Boolean): ParsedRequest? {
        if (intent == null) return null
        val bundle = listOfNotNull(intent.extras, intent.getBundleExtra("bundle"))
            .firstOrNull { it.containsKey(DhizukuVariables.PARAM_CLIENT_UID) } ?: return null
        val binder = bundle.getBinder(DhizukuVariables.PARAM_CLIENT_REQUEST_PERMISSION_BINDER)
        val requestListener = binder?.let {
            runCatching { IDhizukuRequestPermissionListener.Stub.asInterface(it) }.getOrNull()
        }
        val callerUid = bundle.getInt(DhizukuVariables.PARAM_CLIENT_UID, UID_ERR)
        if (requestListener == null || !verifyCallerUid(intent, callerUid, isNewIntent)) {
            denyDetachedListener(requestListener)
            return null
        }
        val packageInfo = packageManager.getPackageInfoForUid(callerUid)
        val packageSignature = packageInfo?.signature
        if (packageInfo == null || packageSignature.isNullOrEmpty()) {
            denyDetachedListener(requestListener)
            return null
        }
        val label = packageInfo.applicationInfo?.loadLabel(packageManager)?.toString()
            ?: packageInfo.packageName
        return ParsedRequest(
            uid = callerUid,
            packageName = packageInfo.packageName,
            signature = packageSignature,
            appLabel = label,
            listener = requestListener
        )
    }

    private fun verifyCallerUid(intent: Intent, claimedUid: Int, isNewIntent: Boolean): Boolean {
        if (claimedUid == UID_ERR || claimedUid < 0) return false

        // On onNewIntent, Activity.launchedFromUid and Activity.referrer still reflect the
        // initial launcher rather than the new intent sender. Only accept onNewIntent if the
        // current activity was already verified for the same UID or callingPackage matches.
        if (isNewIntent) {
            val callingPkg = callingPackage
            if (!callingPkg.isNullOrEmpty()) {
                return isPackageOwnedByUid(callingPkg, claimedUid)
            }
            return uid != UID_ERR && claimedUid == uid
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val launchedUid = launchedFromUid
            if (launchedUid != Process.INVALID_UID) {
                return launchedUid == claimedUid
            }
        }

        val callingPkg = callingPackage
        if (!callingPkg.isNullOrEmpty()) {
            return isPackageOwnedByUid(callingPkg, claimedUid)
        }

        runCatching {
            intent.removeExtra(Intent.EXTRA_REFERRER)
            intent.removeExtra(Intent.EXTRA_REFERRER_NAME)
        }
        val referrerUri = referrer ?: return false
        if (referrerUri.scheme != "android-app") return false
        val referrerPackage = referrerUri.authority ?: return false
        return isPackageOwnedByUid(referrerPackage, claimedUid)
    }

    private fun isPackageOwnedByUid(packageName: String, uid: Int): Boolean {
        val packages = packageManager.getPackagesForUid(uid) ?: return false
        return packageName in packages
    }
}
