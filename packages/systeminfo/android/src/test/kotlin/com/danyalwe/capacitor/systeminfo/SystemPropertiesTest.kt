package com.danyalwe.capacitor.systeminfo

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.io.File

class SystemPropertiesTest {
    private val internal = File("/storage/emulated/0/Android/data/it.alwe.sensorify/files")
    private val card = File("/storage/1234-ABCD/Android/data/it.alwe.sensorify/files")

    @Test
    fun noDirectoriesGivesNull() {
        assertNull(SystemProperties.findRemovableStorageDir(emptyList(), { false }, { true }))
    }

    @Test
    fun internalStorageOnlyGivesNull() {
        assertNull(SystemProperties.findRemovableStorageDir(listOf(internal), { false }, { true }))
    }

    @Test
    fun mountedRemovableCardIsReturned() {
        val found = SystemProperties.findRemovableStorageDir(listOf(internal, card), { it == card }, { true })
        assertEquals(card, found)
    }

    @Test
    fun unmountedRemovableCardGivesNull() {
        assertNull(SystemProperties.findRemovableStorageDir(listOf(internal, card), { it == card }, { false }))
    }

    @Test
    fun missingEntriesAreSkipped() {
        val found = SystemProperties.findRemovableStorageDir(listOf(null, card), { it == card }, { true })
        assertEquals(card, found)
    }
}
