package com.rosan.dhizuku.data.settings.model.room.impl

import android.app.admin.DevicePolicyManager
import android.content.Context
import android.util.Log
import com.rosan.dhizuku.data.settings.model.room.dao.AppDao
import com.rosan.dhizuku.data.settings.model.room.entity.AppEntity
import com.rosan.dhizuku.data.settings.repo.AppRepo
import com.rosan.dhizuku.server.DhizukuState
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.koin.core.component.KoinComponent
import org.koin.core.component.inject

class AppRepoImpl(
    private val dao: AppDao
) : AppRepo, KoinComponent {
    private val writeMutex = Mutex()
    private val context by inject<Context>()

    private val packageManager by lazy { context.packageManager }

    private val devicePolicyManager by lazy {
        context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    }

    override fun flowAll(): Flow<List<AppEntity>> = dao.flowAll()

    override fun flowFind(id: Long): Flow<AppEntity?> = dao.flowFind(id)

    override fun flowFindByUID(uid: Int): Flow<AppEntity?> = dao.flowFindByUID(uid)

    override suspend fun all(): List<AppEntity> = dao.all()

    override suspend fun find(id: Long): AppEntity? = dao.find(id)

    override suspend fun findByUID(uid: Int): AppEntity? = dao.findByUID(uid)

    override suspend fun update(entity: AppEntity) = writeMutex.withLock {
        updateLocked(entity)
    }

    override suspend fun insert(entity: AppEntity) = writeMutex.withLock {
        insertLocked(entity)
    }

    override suspend fun delete(entity: AppEntity) = writeMutex.withLock {
        dao.delete(entity)
        clearDelegatedScopes(entity)
    }

    override suspend fun upsertByUID(uid: Int, transform: (AppEntity?) -> AppEntity): AppEntity =
        writeMutex.withLock {
            val existing = dao.findByUID(uid)
            val transformed = transform(existing)
            val normalized = normalizeBlockedInvariant(
                if (existing != null) {
                    transformed.copy(id = existing.id, createdAt = existing.createdAt)
                } else {
                    transformed
                }
            )
            if (existing == null) {
                insertLocked(normalized)
            } else {
                updateLocked(normalized)
            }
            normalized
        }

    private fun normalizeBlockedInvariant(entity: AppEntity): AppEntity =
        if (entity.blocked && entity.allowApi) entity.copy(allowApi = false) else entity

    private suspend fun updateLocked(entity: AppEntity) {
        val normalized = normalizeBlockedInvariant(entity)
        normalized.modifiedAt = System.currentTimeMillis()
        dao.update(normalized)
        if (!normalized.allowApi || normalized.blocked) {
            clearDelegatedScopes(normalized)
        }
    }

    private suspend fun insertLocked(entity: AppEntity) {
        val normalized = normalizeBlockedInvariant(entity)
        val now = System.currentTimeMillis()
        normalized.createdAt = now
        normalized.modifiedAt = now
        dao.insert(normalized)
    }

    private fun clearDelegatedScopes(entity: AppEntity) {
        if (!DhizukuState.state.isOwner) return
        val packageNames = packageManager.getPackagesForUid(entity.uid) ?: emptyArray()
        packageNames.forEach { packageName ->
            try {
                devicePolicyManager.setDelegatedScopes(
                    DhizukuState.admin,
                    packageName,
                    emptyList()
                )
            } catch (e: Exception) {
                Log.w(TAG, "Failed to clear delegated scopes for $packageName", e)
            }
        }
    }

    private companion object {
        const val TAG = "AppRepoImpl"
    }
}