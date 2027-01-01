package com.sqlpxc.clash341

import com.sqlpxc.clash341.models.Asked
import com.sqlpxc.clash341.models.HostNotice
import com.sqlpxc.clash341.models.HostRun
import com.sqlpxc.clash341.models.SystemDownload
import com.sqlpxc.clash341.models.Wanted
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class ReleaseKeepRulesTest {
    @Test
    fun `what Gson reads of the host keeps its field names under R8`() {
        val keep = Regex("""^-keep class ([\w.]+)\.\*\* \{ \*; \}$""")
        val kept = File("proguard-rules.pro").readLines().mapNotNull { keep.find(it.trim())?.groupValues?.get(1) }

        val read = listOf(Asked::class, HostRun::class, HostNotice::class, Wanted::class, SystemDownload::class)
        for (name in read.map { it.java.name }) {
            assertTrue("$name is outside $kept", kept.any { name.startsWith("$it.") })
        }
    }
}
