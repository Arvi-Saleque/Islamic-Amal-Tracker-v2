package com.amaltracker.app

/**
 * IPv4 + UDP for the content filter's tunnel. The tunnel only carries DNS
 * packets to the filter's own address, so nothing else is needed. Pure, so
 * it can be unit tested.
 */
object IpPacket {
    private const val PROTO_UDP = 17

    /** A UDP datagram read from the tunnel. */
    class Udp(
        val sourceIp: ByteArray,
        val destIp: ByteArray,
        val sourcePort: Int,
        val destPort: Int,
        val payload: ByteArray
    )

    /** Reads an IPv4 UDP packet; null for anything else (IPv6, TCP, fragments). */
    fun parseUdp(packet: ByteArray, length: Int): Udp? {
        if (length < 28) return null
        val version = (packet[0].toInt() ushr 4) and 0x0f
        if (version != 4) return null
        val ihl = (packet[0].toInt() and 0x0f) * 4
        if (ihl < 20 || length < ihl + 8) return null
        if ((packet[9].toInt() and 0xff) != PROTO_UDP) return null
        // More fragments set, or a fragment offset: not a whole datagram.
        val flagsFrag = DnsMessage.u16(packet, 6)
        if (flagsFrag and 0x3fff != 0) return null
        val total = DnsMessage.u16(packet, 2).coerceAtMost(length)
        val udpLen = DnsMessage.u16(packet, ihl + 4)
        if (udpLen < 8 || ihl + udpLen > total) return null
        return Udp(
            sourceIp = packet.copyOfRange(12, 16),
            destIp = packet.copyOfRange(16, 20),
            sourcePort = DnsMessage.u16(packet, ihl),
            destPort = DnsMessage.u16(packet, ihl + 2),
            payload = packet.copyOfRange(ihl + 8, ihl + udpLen)
        )
    }

    /** The reply to [request]: addresses and ports swapped, [payload] inside. */
    fun buildUdpReply(request: Udp, payload: ByteArray): ByteArray {
        val total = 20 + 8 + payload.size
        val p = ByteArray(total)
        p[0] = 0x45
        p[2] = (total ushr 8).toByte(); p[3] = total.toByte()
        p[6] = 0x40 // don't fragment
        p[8] = 64 // ttl
        p[9] = PROTO_UDP.toByte()
        request.destIp.copyInto(p, 12)
        request.sourceIp.copyInto(p, 16)
        val ipSum = checksum(p, 0, 20, 0)
        p[10] = (ipSum ushr 8).toByte(); p[11] = ipSum.toByte()

        val udpLen = 8 + payload.size
        p[20] = (request.destPort ushr 8).toByte(); p[21] = request.destPort.toByte()
        p[22] = (request.sourcePort ushr 8).toByte(); p[23] = request.sourcePort.toByte()
        p[24] = (udpLen ushr 8).toByte(); p[25] = udpLen.toByte()
        payload.copyInto(p, 28)
        // Pseudo header: source, destination, zero, protocol, UDP length.
        var pseudo = 0L
        for (i in 12 until 20 step 2) pseudo += DnsMessage.u16(p, i)
        pseudo += PROTO_UDP + udpLen
        var udpSum = checksum(p, 20, udpLen, pseudo)
        if (udpSum == 0) udpSum = 0xffff
        p[26] = (udpSum ushr 8).toByte(); p[27] = udpSum.toByte()
        return p
    }

    /** The internet checksum of [length] bytes at [start], plus [initial]. */
    fun checksum(b: ByteArray, start: Int, length: Int, initial: Long): Int {
        var sum = initial
        var i = start
        val end = start + length
        while (i + 1 < end) {
            sum += DnsMessage.u16(b, i)
            i += 2
        }
        if (i < end) sum += (b[i].toInt() and 0xff) shl 8
        while (sum ushr 16 != 0L) sum = (sum and 0xffff) + (sum ushr 16)
        return (sum.inv() and 0xffff).toInt()
    }
}
