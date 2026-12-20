package com.danyalwe.capacitor.camera

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class TorchTest {
    @Test
    fun rejectsCamerasWithoutTorch() {
        val calls = mutableListOf<Pair<String, Boolean>>()
        val torch = Torch(hasFlash = { false }, setMode = { id, enabled -> calls.add(id to enabled) })

        assertThrows(TorchUnavailableException::class.java) { torch.set("1", true) }
        assertTrue(calls.isEmpty())
    }

    @Test
    fun switchesTheTorchOfTheGivenCamera() {
        val calls = mutableListOf<Pair<String, Boolean>>()
        val torch = Torch(hasFlash = { it == "0" }, setMode = { id, enabled -> calls.add(id to enabled) })

        torch.set("0", true)
        torch.set("0", false)

        assertEquals(listOf("0" to true, "0" to false), calls)
    }
}
