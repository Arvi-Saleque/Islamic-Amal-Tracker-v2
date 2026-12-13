package com.amaltracker.app

import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.InetSocketAddress
import java.net.Socket
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

/**
 * DNS over HTTPS to a family resolver, for networks that block plain DNS
 * (UDP 53) to outside servers. The socket is made by [newSocket] so the VPN
 * can protect() it (it must not go back into the tunnel), and connects to
 * the resolver's IP directly: looking up the resolver's name would need DNS,
 * which is what this answers.
 */
class DohClient(
    private val host: String,
    private val path: String,
    private val ips: List<String>,
    private val newSocket: () -> Socket
) {
    fun ask(query: ByteArray, timeoutMs: Int): ByteArray? {
        for (ip in ips) {
            val answer = try { askOne(ip, query, timeoutMs) } catch (_: Exception) { null }
            if (answer != null) return answer
        }
        return null
    }

    private fun askOne(ip: String, query: ByteArray, timeoutMs: Int): ByteArray? {
        val raw = newSocket()
        try {
            raw.soTimeout = timeoutMs
            raw.connect(InetSocketAddress(ip, 443), timeoutMs)
            val factory = SSLSocketFactory.getDefault() as SSLSocketFactory
            val tls = factory.createSocket(raw, host, 443, true) as SSLSocket
            tls.use { s ->
                s.soTimeout = timeoutMs
                s.startHandshake()
                if (!HttpsURLConnection.getDefaultHostnameVerifier().verify(host, s.session)) return null
                val out = s.getOutputStream()
                out.write(request(query))
                out.flush()
                return parseResponse(s.getInputStream())
            }
        } finally {
            try { raw.close() } catch (_: Exception) {}
        }
    }

    private fun request(query: ByteArray): ByteArray {
        val head = "POST $path HTTP/1.1\r\n" +
            "Host: $host\r\n" +
            "Content-Type: application/dns-message\r\n" +
            "Accept: application/dns-message\r\n" +
            "Content-Length: ${query.size}\r\n" +
            "Connection: close\r\n\r\n"
        return head.toByteArray(Charsets.US_ASCII) + query
    }

    companion object {
        /** The body of a 200 answer; null for anything else. Pure, for tests. */
        fun parseResponse(input: InputStream): ByteArray? {
            val all = ByteArrayOutputStream()
            val buf = ByteArray(4096)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                all.write(buf, 0, n)
                if (all.size() > 65_536) return null
                val bytes = all.toByteArray()
                val end = headerEnd(bytes)
                if (end >= 0) {
                    val length = contentLength(String(bytes, 0, end, Charsets.US_ASCII))
                    if (length != null && bytes.size - (end + 4) >= length) break
                }
            }
            val bytes = all.toByteArray()
            val end = headerEnd(bytes)
            if (end < 0) return null
            val head = String(bytes, 0, end, Charsets.US_ASCII)
            val status = head.lineSequence().firstOrNull()?.split(' ')?.getOrNull(1)
            if (status != "200") return null
            if (head.lines().any { it.lowercase().startsWith("transfer-encoding:") && it.lowercase().contains("chunked") }) {
                return dechunk(bytes, end + 4)
            }
            val body = bytes.copyOfRange(end + 4, bytes.size)
            val length = contentLength(head) ?: return body.takeIf { it.size >= 12 }
            return if (body.size >= length && length >= 12) body.copyOf(length) else null
        }

        private fun headerEnd(b: ByteArray): Int {
            for (i in 0..b.size - 4) {
                if (b[i] == '\r'.code.toByte() && b[i + 1] == '\n'.code.toByte() &&
                    b[i + 2] == '\r'.code.toByte() && b[i + 3] == '\n'.code.toByte()
                ) return i
            }
            return -1
        }

        private fun contentLength(head: String): Int? = head.lines()
            .firstOrNull { it.lowercase().startsWith("content-length:") }
            ?.substringAfter(':')?.trim()?.toIntOrNull()

        private fun dechunk(b: ByteArray, start: Int): ByteArray? {
            val out = ByteArrayOutputStream()
            var i = start
            while (i < b.size) {
                var lineEnd = i
                while (lineEnd + 1 < b.size && !(b[lineEnd] == '\r'.code.toByte() && b[lineEnd + 1] == '\n'.code.toByte())) lineEnd++
                if (lineEnd + 1 >= b.size) return null
                val size = String(b, i, lineEnd - i, Charsets.US_ASCII).substringBefore(';').trim().toIntOrNull(16) ?: return null
                if (size == 0) break
                val dataStart = lineEnd + 2
                if (dataStart + size > b.size) return null
                out.write(b, dataStart, size)
                i = dataStart + size + 2
            }
            return out.toByteArray().takeIf { it.size >= 12 }
        }
    }
}
