package com.amaltracker.app

import java.io.ByteArrayOutputStream

/**
 * The small part of the DNS wire format the content filter needs (RFC 1035):
 * read the question of a query, read the A/AAAA answers of a response, and
 * build blocked, NXDOMAIN and rewritten (SafeSearch) answers. Pure, so it
 * can be unit tested.
 */
object DnsMessage {
    const val TYPE_A = 1
    const val TYPE_CNAME = 5
    const val TYPE_AAAA = 28
    private const val CLASS_IN = 1
    private const val HEADER = 12

    const val RCODE_NOERROR = 0
    const val RCODE_SERVFAIL = 2
    const val RCODE_NXDOMAIN = 3

    /** The first question of a message. [end] is the offset after it. */
    data class Question(val id: Int, val name: String, val type: Int, val qclass: Int, val end: Int)

    fun u16(b: ByteArray, at: Int): Int = ((b[at].toInt() and 0xff) shl 8) or (b[at + 1].toInt() and 0xff)

    /** Reads the question, or null when the message is not a plain query. */
    fun parseQuestion(msg: ByteArray, length: Int = msg.size): Question? {
        if (length < HEADER + 5) return null
        val qdCount = u16(msg, 4)
        if (qdCount < 1) return null
        val (name, after) = readName(msg, HEADER, length) ?: return null
        if (after + 4 > length) return null
        return Question(
            id = u16(msg, 0),
            name = name.lowercase().trimEnd('.'),
            type = u16(msg, after),
            qclass = u16(msg, after + 2),
            end = after + 4
        )
    }

    /** A name at [start]; follows compression pointers. Returns the name and the offset after it. */
    fun readName(msg: ByteArray, start: Int, length: Int = msg.size): Pair<String, Int>? {
        val labels = ArrayList<String>()
        var pos = start
        var end = -1
        var jumps = 0
        while (true) {
            if (pos >= length) return null
            val len = msg[pos].toInt() and 0xff
            when {
                len == 0 -> {
                    if (end < 0) end = pos + 1
                    return labels.joinToString(".") to end
                }
                len and 0xc0 == 0xc0 -> {
                    if (pos + 1 >= length || ++jumps > 16) return null
                    if (end < 0) end = pos + 2
                    pos = ((len and 0x3f) shl 8) or (msg[pos + 1].toInt() and 0xff)
                }
                len > 63 -> return null
                else -> {
                    if (pos + 1 + len > length) return null
                    labels.add(String(msg, pos + 1, len, Charsets.ISO_8859_1))
                    pos += 1 + len
                }
            }
        }
    }

    /** A query for [name] with [type], with message id [id]. */
    fun buildQuery(id: Int, name: String, type: Int): ByteArray {
        val out = ByteArrayOutputStream()
        out.write16(id)
        out.write16(0x0100) // recursion desired
        out.write16(1); out.write16(0); out.write16(0); out.write16(0)
        out.writeName(name)
        out.write16(type)
        out.write16(CLASS_IN)
        return out.toByteArray()
    }

    /** The raw addresses (4 or 16 bytes) of the A or AAAA answers. */
    fun answerAddresses(msg: ByteArray, length: Int = msg.size): List<ByteArray> {
        if (length < HEADER) return emptyList()
        val qd = u16(msg, 4)
        val an = u16(msg, 6)
        var pos = HEADER
        repeat(qd) {
            val (_, after) = readName(msg, pos, length) ?: return emptyList()
            pos = after + 4
        }
        val out = ArrayList<ByteArray>()
        repeat(an) {
            val (_, after) = readName(msg, pos, length) ?: return out
            if (after + 10 > length) return out
            val type = u16(msg, after)
            val rdLen = u16(msg, after + 8)
            val rdStart = after + 10
            if (rdStart + rdLen > length) return out
            if ((type == TYPE_A && rdLen == 4) || (type == TYPE_AAAA && rdLen == 16)) {
                out.add(msg.copyOfRange(rdStart, rdStart + rdLen))
            }
            pos = rdStart + rdLen
        }
        return out
    }

    fun responseCode(msg: ByteArray): Int = if (msg.size < 4) RCODE_SERVFAIL else msg[3].toInt() and 0x0f

    /**
     * True when a filtering resolver blocked the name: every A/AAAA answer is
     * the all-zero address (Cloudflare for Families and CleanBrowsing answer
     * 0.0.0.0 / :: for blocked names).
     */
    fun isBlockedAnswer(msg: ByteArray, length: Int = msg.size): Boolean {
        val addresses = answerAddresses(msg, length)
        return addresses.isNotEmpty() && addresses.all { a -> a.all { it.toInt() == 0 } }
    }

    /** A reply to [query] with no answers and [rcode]. */
    fun emptyReply(query: ByteArray, q: Question, rcode: Int): ByteArray {
        val out = ByteArrayOutputStream()
        writeReplyHeader(out, query, q, rcode, answers = 0)
        out.write(query, HEADER, q.end - HEADER)
        return out.toByteArray()
    }

    /**
     * The blocked reply: A gets 0.0.0.0, AAAA gets ::, other types get no
     * answer. Apps then fail to connect, like with a family resolver.
     */
    fun blockedReply(query: ByteArray, q: Question): ByteArray = when (q.type) {
        TYPE_A -> addressReply(query, q, listOf(ByteArray(4)), ttl = 60)
        TYPE_AAAA -> addressReply(query, q, listOf(ByteArray(16)), ttl = 60)
        else -> emptyReply(query, q, RCODE_NOERROR)
    }

    /**
     * A reply to [query] whose answers are [addresses] under the asked
     * name (for SafeSearch the addresses come from the forced host).
     */
    fun addressReply(query: ByteArray, q: Question, addresses: List<ByteArray>, ttl: Int): ByteArray {
        val wanted = if (q.type == TYPE_AAAA) 16 else 4
        val usable = addresses.filter { it.size == wanted }
        val out = ByteArrayOutputStream()
        writeReplyHeader(out, query, q, RCODE_NOERROR, answers = usable.size)
        out.write(query, HEADER, q.end - HEADER)
        for (address in usable) {
            out.write16(0xc00c) // pointer to the question's name
            out.write16(if (wanted == 16) TYPE_AAAA else TYPE_A)
            out.write16(CLASS_IN)
            out.write16((ttl ushr 16) and 0xffff)
            out.write16(ttl and 0xffff)
            out.write16(wanted)
            out.write(address)
        }
        return out.toByteArray()
    }

    /** [msg] with its id set to [id] (cached answers). */
    fun withId(msg: ByteArray, id: Int): ByteArray = msg.copyOf().also {
        it[0] = (id ushr 8).toByte()
        it[1] = id.toByte()
    }

    private fun writeReplyHeader(out: ByteArrayOutputStream, query: ByteArray, q: Question, rcode: Int, answers: Int) {
        out.write16(q.id)
        val rd = query[2].toInt() and 0x01
        // QR=1, opcode 0, RD copied, RA=1.
        out.write(0x80 or rd)
        out.write(0x80 or (rcode and 0x0f))
        out.write16(1)
        out.write16(answers)
        out.write16(0)
        out.write16(0)
    }

    private fun ByteArrayOutputStream.write16(value: Int) {
        write((value ushr 8) and 0xff)
        write(value and 0xff)
    }

    private fun ByteArrayOutputStream.writeName(name: String) {
        for (label in name.trimEnd('.').split('.')) {
            if (label.isEmpty()) continue
            val bytes = label.toByteArray(Charsets.ISO_8859_1)
            write(bytes.size.coerceAtMost(63))
            write(bytes, 0, bytes.size.coerceAtMost(63))
        }
        write(0)
    }
}
