package com.amaltracker.app

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ContentFilterDnsTest {
    private val moderate = DnsFilterPolicy.YoutubeMode.MODERATE

    @Test
    fun queryRoundTrip() {
        val query = DnsMessage.buildQuery(0x1234, "www.Google.com", DnsMessage.TYPE_A)
        val q = DnsMessage.parseQuestion(query)
        assertNotNull(q)
        assertEquals(0x1234, q!!.id)
        assertEquals("www.google.com", q.name)
        assertEquals(DnsMessage.TYPE_A, q.type)
        assertEquals(query.size, q.end)
    }

    @Test
    fun addressReplyCarriesTheAddressesUnderTheAskedName() {
        val query = DnsMessage.buildQuery(7, "www.youtube.com", DnsMessage.TYPE_A)
        val q = DnsMessage.parseQuestion(query)!!
        val ip = byteArrayOf(216.toByte(), 239.toByte(), 38, 119)
        val reply = DnsMessage.addressReply(query, q, listOf(ip, ByteArray(16)), ttl = 300)
        val back = DnsMessage.parseQuestion(reply)!!
        assertEquals("www.youtube.com", back.name)
        assertEquals(7, back.id)
        val answers = DnsMessage.answerAddresses(reply)
        assertEquals(1, answers.size) // the 16-byte one does not fit an A question
        assertArrayEquals(ip, answers[0])
        assertEquals(DnsMessage.RCODE_NOERROR, DnsMessage.responseCode(reply))
        assertFalse(DnsMessage.isBlockedAnswer(reply))
    }

    @Test
    fun blockedReplyIsZeroAddress() {
        val a = DnsMessage.buildQuery(1, "dns.google", DnsMessage.TYPE_A)
        val ra = DnsMessage.blockedReply(a, DnsMessage.parseQuestion(a)!!)
        assertTrue(DnsMessage.isBlockedAnswer(ra))
        val aaaa = DnsMessage.buildQuery(2, "dns.google", DnsMessage.TYPE_AAAA)
        val raaaa = DnsMessage.blockedReply(aaaa, DnsMessage.parseQuestion(aaaa)!!)
        assertEquals(16, DnsMessage.answerAddresses(raaaa)[0].size)
        assertTrue(DnsMessage.isBlockedAnswer(raaaa))
    }

    @Test
    fun nxdomainReply() {
        val query = DnsMessage.buildQuery(3, DnsFilterPolicy.FIREFOX_CANARY, DnsMessage.TYPE_A)
        val reply = DnsMessage.emptyReply(query, DnsMessage.parseQuestion(query)!!, DnsMessage.RCODE_NXDOMAIN)
        assertEquals(DnsMessage.RCODE_NXDOMAIN, DnsMessage.responseCode(reply))
        assertTrue(DnsMessage.answerAddresses(reply).isEmpty())
    }

    @Test
    fun withIdChangesOnlyTheId() {
        val query = DnsMessage.buildQuery(3, "example.com", DnsMessage.TYPE_A)
        val other = DnsMessage.withId(query, 0xbeef)
        assertEquals(0xbeef, DnsMessage.parseQuestion(other)!!.id)
        assertEquals(3, DnsMessage.parseQuestion(query)!!.id)
    }

    @Test
    fun brokenMessagesAreIgnored() {
        assertEquals(null, DnsMessage.parseQuestion(ByteArray(5)))
        // A pointer loop must not hang.
        val loop = ByteArray(20)
        loop[5] = 1
        loop[12] = 0xc0.toByte(); loop[13] = 12
        assertEquals(null, DnsMessage.parseQuestion(loop))
    }

    @Test
    fun udpReplyRoundTrip() {
        val request = IpPacket.Udp(
            sourceIp = byteArrayOf(10, 111, 222.toByte(), 2),
            destIp = byteArrayOf(10, 111, 222.toByte(), 1),
            sourcePort = 40000,
            destPort = 53,
            payload = byteArrayOf(1, 2, 3)
        )
        val payload = DnsMessage.buildQuery(9, "a.b", DnsMessage.TYPE_A)
        val packet = IpPacket.buildUdpReply(request, payload)
        val parsed = IpPacket.parseUdp(packet, packet.size)!!
        assertArrayEquals(request.destIp, parsed.sourceIp)
        assertArrayEquals(request.sourceIp, parsed.destIp)
        assertEquals(53, parsed.sourcePort)
        assertEquals(40000, parsed.destPort)
        assertArrayEquals(payload, parsed.payload)
        // A correct IP header sums to zero.
        assertEquals(0, IpPacket.checksum(packet, 0, 20, 0))
    }

    @Test
    fun ipv6AndTcpAreIgnored() {
        val v6 = ByteArray(60).also { it[0] = 0x60 }
        assertEquals(null, IpPacket.parseUdp(v6, v6.size))
        val tcp = ByteArray(40).also { it[0] = 0x45; it[9] = 6 }
        assertEquals(null, IpPacket.parseUdp(tcp, tcp.size))
    }

    @Test
    fun safeSearchRewrites() {
        fun d(name: String, safe: Boolean = true, yt: DnsFilterPolicy.YoutubeMode = moderate) =
            DnsFilterPolicy.decide(name, safe, yt)
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.GOOGLE_SAFE), d("www.google.com"))
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.GOOGLE_SAFE), d("www.google.com.bd."))
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.GOOGLE_SAFE), d("google.co.in"))
        assertEquals(DnsFilterPolicy.Decision.Forward, d("mail.google.com"))
        assertEquals(DnsFilterPolicy.Decision.Forward, d("www.google.com", safe = false))
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.BING_STRICT), d("www.bing.com"))
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.DUCKDUCKGO_SAFE), d("duckduckgo.com"))
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.YOUTUBE_MODERATE), d("m.youtube.com"))
        assertEquals(
            DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.YOUTUBE_STRICT),
            d("youtubei.googleapis.com", yt = DnsFilterPolicy.YoutubeMode.STRICT)
        )
        assertEquals(DnsFilterPolicy.Decision.Forward, d("www.youtube.com", yt = DnsFilterPolicy.YoutubeMode.OFF))
        // YouTube's restriction does not depend on the SafeSearch switch.
        assertEquals(DnsFilterPolicy.Decision.Rewrite(DnsFilterPolicy.YOUTUBE_MODERATE), d("www.youtube.com", safe = false))
    }

    @Test
    fun encryptedDnsIsClosedButFamilyHostsStay() {
        fun d(name: String) = DnsFilterPolicy.decide(name, true, moderate)
        assertEquals(DnsFilterPolicy.Decision.Block, d("dns.google"))
        assertEquals(DnsFilterPolicy.Decision.Block, d("mozilla.cloudflare-dns.com"))
        assertEquals(DnsFilterPolicy.Decision.Block, d("chrome.cloudflare-dns.com"))
        assertEquals(DnsFilterPolicy.Decision.Block, d("abc.dns.nextdns.io"))
        assertEquals(DnsFilterPolicy.Decision.Forward, d("family.cloudflare-dns.com"))
        assertEquals(DnsFilterPolicy.Decision.Forward, d("family-filter-dns.cleanbrowsing.org"))
        assertEquals(DnsFilterPolicy.Decision.NoSuchName, d("use-application-dns.net"))
        assertEquals(DnsFilterPolicy.Decision.Forward, d("example.com"))
        assertEquals(DnsFilterPolicy.Decision.Forward, d("notdns.google.org"))
    }
}
