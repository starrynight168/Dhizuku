package com.rosan.dhizuku

import android.app.Application
import android.content.Context
import android.content.pm.PackageManager
import android.util.Log

import com.rosan.dhizuku.di.init.appModules
import com.rosan.dhizuku.data.common.util.UserSetupCompleteBypass
import com.rosan.dhizuku.server.DhizukuState

import org.koin.android.ext.koin.androidContext
import org.koin.android.ext.koin.androidLogger
import org.koin.core.component.KoinComponent
import org.koin.core.context.startKoin
import org.koin.core.logger.Level
import org.koin.dsl.module
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex

import rikka.shizuku.Shizuku
import rikka.sui.Sui

class App : Application(), KoinComponent {
    private val appScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val restoreTriggerMutex = Mutex()

    private val shizukuBinderReceivedListener = Shizuku.OnBinderReceivedListener {
        triggerPendingSetupRestore("shizuku_binder_received")
    }

    private val shizukuPermissionResultListener =
        Shizuku.OnRequestPermissionResultListener { _, grantResult ->
            if (grantResult == PackageManager.PERMISSION_GRANTED) {
                triggerPendingSetupRestore("shizuku_permission_granted")
            }
        }

    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        // MyDhizukuProvider is published before Application.onCreate() runs, so binder
        // calls can arrive while the process is still starting up. Start Koin as early
        // as possible, otherwise any call into MyDhizukuService fails (or crashes) with
        // "KoinApplication has not been started" (#205).
        startKoin {
            androidLogger(Level.ERROR)
            androidContext(this@App)
            modules(appModules)
            modules(module { single { this@App } })
        }
    }

    override fun onCreate() {
        super.onCreate()
        DhizukuState.sync(this, grantPermissions = false)
        appScope.launch {
            runCatching { DhizukuState.sync(this@App) }
        }
        Sui.init(packageName)
        Shizuku.addBinderReceivedListenerSticky(shizukuBinderReceivedListener)
        Shizuku.addRequestPermissionResultListener(shizukuPermissionResultListener)
        triggerPendingSetupRestore("app_startup")
    }

    private fun triggerPendingSetupRestore(trigger: String) {
        appScope.launch {
            if (!restoreTriggerMutex.tryLock()) return@launch
            try {
                if (!UserSetupCompleteBypass.hasPending(this@App)) return@launch
                repeat(RESTORE_MAX_ATTEMPTS) { attempt ->
                    val restored = runCatching {
                        UserSetupCompleteBypass.restorePending(this@App)
                    }.getOrElse { error ->
                        Log.w(TAG, "Setup restore attempt ${attempt + 1} failed ($trigger)", error)
                        false
                    }
                    if (restored) return@launch
                    if (attempt + 1 < RESTORE_MAX_ATTEMPTS) {
                        delay(1000L * (attempt + 1))
                    }
                }
                Log.w(TAG, "Pending user_setup_complete restore did not finish after $RESTORE_MAX_ATTEMPTS attempts ($trigger)")
            } finally {
                restoreTriggerMutex.unlock()
            }
        }
    }

    private companion object {
        const val TAG = "DhizukuApp"
        const val RESTORE_MAX_ATTEMPTS = 3
    }
}
