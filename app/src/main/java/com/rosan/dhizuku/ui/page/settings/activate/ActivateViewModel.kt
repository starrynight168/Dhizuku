package com.rosan.dhizuku.ui.page.settings.activate

import android.annotation.SuppressLint
import android.app.admin.DeviceAdminInfo
import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.app.admin.IDevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.IBinder
import android.os.IInterface
import android.os.PersistableBundle
import android.system.Os

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope

import com.rosan.dhizuku.api.Dhizuku
import com.rosan.dhizuku.data.common.util.has
import com.rosan.dhizuku.data.common.util.requireDhizukuPermissionGranted
import com.rosan.dhizuku.data.common.util.requireShizukuPermissionGranted
import com.rosan.dhizuku.data.common.util.UserSetupCompleteBypass
import com.rosan.dhizuku.server.DhizukuState

import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

import org.koin.core.component.KoinComponent
import org.koin.core.component.inject

import org.xmlpull.v1.XmlPullParserException

import java.io.IOException
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Method

import rikka.shizuku.ShizukuBinderWrapper

class ActivateViewModel : ViewModel(), KoinComponent {
    enum class Mode { Dhizuku, Shizuku }

    private val context by inject<Context>()

    private val packageManager by lazy {
        context.packageManager
    }

    private val devicePolicyManager by lazy {
        context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    }

    @Volatile
    var state = ActivateViewState()
        private set

    private var collectDataJob: Job? = null

    fun collectData() {
        state = state.copy(loading = true)
        collectDataJob?.cancel()
        collectDataJob = viewModelScope.launch(Dispatchers.IO) {
            // http://aospxref.com/android-14.0.0_r2/xref/packages/apps/Settings/src/com/android/settings/applications/specialaccess/deviceadmin/DeviceAdminListPreferenceController.java#271

            val flags = PackageManager.GET_META_DATA

            val data = packageManager.queryBroadcastReceivers(
                Intent(DeviceAdminReceiver.ACTION_DEVICE_ADMIN_ENABLED),
                flags
            ).mapNotNull {
                if (it == null) return@mapNotNull null
                try {
                    return@mapNotNull DeviceAdminInfo(context, it)
                } catch (ignored: XmlPullParserException) {
                } catch (ignored: IOException) {
                }
                return@mapNotNull null
            }.filter {
                if (!it.isVisible) return@filter false
                !it.activityInfo.applicationInfo.flags.has(ApplicationInfo.FLAG_SYSTEM)
            }.map {
                val component = it.component
                ActivateViewData(
                    admin = it,
                    enabled = devicePolicyManager.isAdminActive(component)
                            && devicePolicyManager.isDeviceOwnerApp(component.packageName)
                )
            }.sortedBy {
                it.admin.packageName
            }
            state = state.copy(data = data, loading = false)
        }
    }

    private val activationGate = ActivationGate()
    private var activateJob: Deferred<Unit>? = null

    fun cancel(expected: Deferred<Unit>? = null): Boolean = synchronized(activationGate) {
        if (expected != null && activateJob !== expected) return@synchronized false
        if (!activationGate.cancel()) return@synchronized false
        activateJob?.cancel()
        activateJob = null
        state = state.copy(status = ActivateViewState.Status.Waiting)
        true
    }

    fun activateAsDeviceOwner(mode: Mode, comp: ComponentName): Deferred<Unit> =
        startActivation { ticket ->
            when (mode) {
                Mode.Dhizuku -> activateByDhizuku(comp, ticket)
                Mode.Shizuku -> activateAsDeviceOwnerByShizuku(comp, ticket)
            }
        }

    fun activateAsProfileOwner(mode: Mode, comp: ComponentName): Deferred<Unit> =
        startActivation { ticket ->
            when (mode) {
                Mode.Dhizuku -> activateByDhizuku(comp, ticket)
                Mode.Shizuku -> activateAsProfileOwnerByShizuku(comp, ticket)
            }
        }

    private fun startActivation(action: suspend (ActivationGate.Ticket) -> Unit): Deferred<Unit> =
        synchronized(activationGate) {
            val ticket = activationGate.start()
            state = state.copy(status = ActivateViewState.Status.Running)
            viewModelScope.async(Dispatchers.IO) {
                var failure: Throwable? = null
                try {
                    action(ticket)
                } catch (error: Throwable) {
                    val cause = if (error is InvocationTargetException) error.targetException else error
                    failure = cause
                    throw cause
                } finally {
                    synchronized(activationGate) {
                        if (activationGate.finish(ticket)) {
                            activateJob = null
                            state = state.copy(status = if (failure is CancellationException) {
                                ActivateViewState.Status.Waiting
                            } else {
                                ActivateViewState.Status.End(error = failure)
                            })
                        }
                    }
                }
            }.also { activateJob = it }
        }

    private fun beginOwnershipChange(ticket: ActivationGate.Ticket) {
        if (!activationGate.beginCommit(ticket)) throw CancellationException("Activation cancelled")
    }

    @SuppressLint("NewApi")
    private suspend fun activateByDhizuku(comp: ComponentName, ticket: ActivationGate.Ticket) =
        requireDhizukuPermissionGranted {
            beginOwnershipChange(ticket)
            withWrappedPolicyService(wrapper = {
                Dhizuku.binderWrapper(it)
            }) {
                it.policyMethod("transferOwnership", arrayOf(ComponentName::class.java,
                    ComponentName::class.java, PersistableBundle::class.java))
                    .invoke(it, Dhizuku.getOwnerComponent(), comp, null)
            }
            DhizukuState.sync(context)
        }

    @SuppressLint("PrivateApi")
    private suspend fun activateAsDeviceOwnerByShizuku(who: ComponentName, ticket: ActivationGate.Ticket) =
        requireShizukuPermissionGranted() {
            // wait for the account cache be refreshed
            delay(1500)
            val userId = Os.getuid() / 100000
            UserSetupCompleteBypass.runWithTemporaryBypass(context, userId) {
                beginOwnershipChange(ticket)
                withWrappedPolicyService(wrapper = {
                    ShizukuBinderWrapper(it)
                }) {
                    if (!it.isAdminActive(who, userId)) it.setActiveAdmin(who, userId)
                    it.setDeviceOwner(who, userId)
                }
            }
        }

    @SuppressLint("PrivateApi")
    private suspend fun activateAsProfileOwnerByShizuku(who: ComponentName, ticket: ActivationGate.Ticket) =
        requireShizukuPermissionGranted() {
            // wait for the account cache be refreshed
            delay(1500)
            val userId = Os.getuid() / 100000
            UserSetupCompleteBypass.runWithTemporaryBypass(context, userId) {
                beginOwnershipChange(ticket)
                withWrappedPolicyService(wrapper = {
                    ShizukuBinderWrapper(it)
                }) {
                    if (!it.isAdminActive(who, userId)) it.setActiveAdmin(who, userId)
                    it.setProfileOwner(who, userId)
                }
            }
        }

    private val componentType = ComponentName::class.java
    private val intType = Int::class.javaPrimitiveType!!
    private val booleanType = Boolean::class.javaPrimitiveType!!

    private fun IDevicePolicyManager.policyMethod(
        name: String,
        vararg signatures: Array<Class<*>>
    ): Method {
        for (signature in signatures) {
            try {
                return IDevicePolicyManager::class.java.getMethod(name, *signature)
            } catch (_: NoSuchMethodException) {
            }
        }
        throw NoSuchMethodException("Unsupported device policy method: $name")
    }

    private fun IDevicePolicyManager.isAdminActive(who: ComponentName, userId: Int) =
        policyMethod("isAdminActive", arrayOf(componentType, intType))
            .invoke(this, who, userId) as Boolean

    private fun IDevicePolicyManager.setActiveAdmin(who: ComponentName, userId: Int) {
        val method = policyMethod("setActiveAdmin",
            arrayOf(componentType, booleanType, intType, String::class.java),
            arrayOf(componentType, booleanType, intType))
        if (method.parameterCount == 4) method.invoke(this, who, true, userId, null)
        else method.invoke(this, who, true, userId)
    }

    private fun IDevicePolicyManager.setDeviceOwner(who: ComponentName, userId: Int) {
        val method = policyMethod("setDeviceOwner",
            arrayOf(componentType, intType, booleanType),
            arrayOf(componentType, String::class.java, intType, booleanType),
            arrayOf(componentType, String::class.java, intType))
        val success = when (method.parameterCount) {
            4 -> method.invoke(this, who, null, userId, true)
            else -> if (method.parameterTypes[1] == intType) method.invoke(this, who, userId, true)
            else method.invoke(this, who, null, userId)
        }
        check(success == true) {
            "Android refused to set $who as device owner. Check system accounts, additional users, and device setup state."
        }
    }

    private fun IDevicePolicyManager.setProfileOwner(who: ComponentName, userId: Int) {
        val method = policyMethod("setProfileOwner",
            arrayOf(componentType, intType),
            arrayOf(componentType, String::class.java, intType))
        val success = if (method.parameterCount == 2) method.invoke(this, who, userId)
        else method.invoke(this, who, null, userId)
        check(success == true) {
            "Android refused to set $who as profile owner. Check the selected user and device setup state."
        }
    }

    @SuppressLint("PrivateApi")
    private fun withWrappedPolicyService(
        wrapper: (IBinder) -> IBinder,
        action: (IDevicePolicyManager) -> Unit
    ) {
        val manager =
            context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val field = DevicePolicyManager::class.java.getDeclaredField("mService")
            .also { it.isAccessible = true }
        val service = checkNotNull(field.get(manager) as? IInterface) {
            "Device policy service is unavailable"
        }
        val wrapped = checkNotNull(IDevicePolicyManager.Stub.asInterface(wrapper(service.asBinder()))) {
            "Unable to create wrapped device policy service"
        }
        action(wrapped)
    }
}
