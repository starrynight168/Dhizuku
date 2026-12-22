package com.rosan.dhizuku.data.settings.model.preferences.impl

import android.content.Context
import android.content.BroadcastReceiver
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.os.UserManager
import androidx.core.content.ContextCompat
import androidx.core.content.edit
import com.rosan.dhizuku.data.common.util.asFlow
import com.rosan.dhizuku.data.settings.repo.SettingsRepo
import kotlinx.coroutines.flow.Flow
import org.koin.core.component.KoinComponent
import org.koin.core.component.inject

class SettingsRepoImpl : SettingsRepo, KoinComponent {
    private val context by inject<Context>()

    private val devicePrefs: SharedPreferences by lazy {
        context.createDeviceProtectedStorageContext()
            .getSharedPreferences("dhizuku_settings", Context.MODE_PRIVATE)
    }

    private val prefs: SharedPreferences
        get() = synchronized(migrationLock) {
            val target = devicePrefs
            if (!target.getBoolean("settings_migrated", false) &&
                context.getSystemService(UserManager::class.java).isUserUnlocked
            ) {
                val source = context.getSharedPreferences("dhizuku_settings", Context.MODE_PRIVATE)
                val edit = target.edit()
                for ((key, default) in settingDefaults) {
                    if (!target.contains(key)) edit.putBoolean(key, source.getBoolean(key, default))
                }
                check(edit.putBoolean("settings_migrated", true).commit()) {
                    "Unable to migrate settings to device-protected storage"
                }
            }
            target
        }

    init {
        if (!context.getSystemService(UserManager::class.java).isUserUnlocked) {
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    if (intent.action == Intent.ACTION_USER_UNLOCKED) {
                        prefs
                        context.unregisterReceiver(this)
                    }
                }
            }
            ContextCompat.registerReceiver(context, receiver, IntentFilter(Intent.ACTION_USER_UNLOCKED),
                ContextCompat.RECEIVER_NOT_EXPORTED)
        }
        prefs
    }

    private fun writablePrefs(): SharedPreferences = prefs.also {
        check(it.getBoolean("settings_migrated", false)) { "Settings are unavailable before unlock" }
    }

    private companion object {
        val migrationLock = Any()
        val settingDefaults = mapOf(
            "whitelist_mode" to false,
            "dhizuku_enabled" to true,
            "donate_button_hidden" to false,
            "allow_ownership_changes" to false,
            "biometric_enabled" to false,
        )
    }

    override fun flowWhitelistMode(): Flow<Boolean> =
        prefs.asFlow("whitelist_mode", false)

    override fun flowDhizukuEnabled(): Flow<Boolean> =
        prefs.asFlow("dhizuku_enabled", false)

    override fun flowDonateButtonHidden(): Flow<Boolean> =
        prefs.asFlow("donate_button_hidden", false)

    override fun flowAllowOwnershipChanges(): Flow<Boolean> =
        prefs.asFlow("allow_ownership_changes", false)

    override fun flowBiometricEnabled(): Flow<Boolean> =
        prefs.asFlow("biometric_enabled", false)

    override var isWhitelistMode: Boolean
        get() = prefs.getBoolean("whitelist_mode", false)
        set(value) = writablePrefs().edit(true) {
            putBoolean("whitelist_mode", value)
        }

    override var isDhizukuEnabled: Boolean
        get() = prefs.getBoolean("dhizuku_enabled", false)
        set(value) = writablePrefs().edit(true) {
            putBoolean("dhizuku_enabled", value)
        }

    override var isDonateButtonHidden: Boolean
        get() = prefs.getBoolean("donate_button_hidden", false)
        set(value) = writablePrefs().edit(true) {
            putBoolean("donate_button_hidden", value)
        }

    override var isAllowOwnershipChanges: Boolean
        get() = prefs.getBoolean("allow_ownership_changes", false)
        set(value) = writablePrefs().edit(true) {
            putBoolean("allow_ownership_changes", value)
        }

    override var isBiometricEnabled: Boolean
        get() = prefs.getBoolean("biometric_enabled", false)
        set(value) = writablePrefs().edit(true) {
            putBoolean("biometric_enabled", value)
        }
}
