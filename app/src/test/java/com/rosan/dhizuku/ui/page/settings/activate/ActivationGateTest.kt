package com.rosan.dhizuku.ui.page.settings.activate

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ActivationGateTest {
    @Test
    fun cancellationPreventsAnOldActivationFromCommitting() {
        val gate = ActivationGate()
        val old = gate.start()
        assertTrue(gate.cancel())
        val next = gate.start()
        assertFalse(gate.beginCommit(old))
        assertFalse(gate.finish(old))
        assertTrue(gate.beginCommit(next))
    }

    @Test
    fun committedActivationCannotBeCancelled() {
        val gate = ActivationGate()
        val ticket = gate.start()
        assertTrue(gate.beginCommit(ticket))
        assertFalse(gate.cancel())
        assertTrue(gate.finish(ticket))
        val next = gate.start()
        assertTrue(gate.cancel())
        assertFalse(gate.beginCommit(next))
    }
}
