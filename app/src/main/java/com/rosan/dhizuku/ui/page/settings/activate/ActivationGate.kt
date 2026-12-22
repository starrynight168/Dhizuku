package com.rosan.dhizuku.ui.page.settings.activate

internal class ActivationGate {
    class Ticket internal constructor()

    private var current: Ticket? = null
    private var committing = false

    @Synchronized
    fun start(): Ticket {
        check(current == null) { "Activation already running" }
        return Ticket().also { current = it }
    }

    @Synchronized
    fun beginCommit(ticket: Ticket): Boolean {
        if (current !== ticket) return false
        committing = true
        return true
    }

    @Synchronized
    fun cancel(): Boolean {
        if (current == null || committing) return false
        current = null
        return true
    }

    @Synchronized
    fun finish(ticket: Ticket): Boolean {
        if (current !== ticket) return false
        current = null
        committing = false
        return true
    }
}
