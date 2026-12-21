package com.rosan.dhizuku.data.settings.model.room.impl

import com.rosan.dhizuku.data.settings.model.room.entity.AppEntity
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AppPermissionInvariantTest {
    @Test
    fun blockedAppsCannotRetainApiAccess() {
        val result = normalizeBlockedInvariant(AppEntity(uid = 10001, signature = "test", allowApi = true, blocked = true))
        assertTrue(result.blocked)
        assertFalse(result.allowApi)
    }

    @Test
    fun unblockedAppsKeepTheirPermissionState() {
        assertTrue(normalizeBlockedInvariant(AppEntity(uid = 10001, signature = "test", allowApi = true)).allowApi)
        assertFalse(normalizeBlockedInvariant(AppEntity(uid = 10002, signature = "test", allowApi = false)).allowApi)
    }
}
