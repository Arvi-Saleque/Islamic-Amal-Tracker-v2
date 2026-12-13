package com.amaltracker.app

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.io.ByteArrayInputStream

class DohClientTest {
    private val body = ByteArray(40) { it.toByte() }

    private fun parse(head: String, payload: ByteArray = body) =
        DohClient.parseResponse(ByteArrayInputStream(head.toByteArray() + payload))

    @Test
    fun readsBodyByContentLength() {
        val got = parse("HTTP/1.1 200 OK\r\nContent-Type: application/dns-message\r\nContent-Length: 40\r\n\r\n")
        assertArrayEquals(body, got)
    }

    @Test
    fun readsChunkedBody() {
        val chunked = "28\r\n".toByteArray() + body + "\r\n0\r\n\r\n".toByteArray()
        val got = parse("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n", chunked)
        assertArrayEquals(body, got)
    }

    @Test
    fun refusesErrors() {
        assertNull(parse("HTTP/1.1 400 Bad Request\r\nContent-Length: 40\r\n\r\n"))
        assertNull(parse("HTTP/1.1 200 OK\r\nContent-Length: 40\r\n", ByteArray(0)))
    }
}
