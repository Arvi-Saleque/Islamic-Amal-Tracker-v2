package com.amaltracker.app

/**
 * What the content filter's DNS does with one name. The adult-content lists
 * live in the upstream family resolvers (Cloudflare for Families 1.1.1.3,
 * CleanBrowsing Family); this only adds forced SafeSearch and closes the
 * usual ways around the filter (encrypted DNS of browsers). No ad or tracker
 * blocking: Play's VpnService policy does not allow it.
 */
object DnsFilterPolicy {
    sealed class Decision {
        /** Ask the upstream family resolver. */
        object Forward : Decision()

        /** Answer 0.0.0.0 / :: ourselves. */
        object Block : Decision()

        /** Answer "no such name" (Firefox's DoH canary). */
        object NoSuchName : Decision()

        /** Answer with the addresses of [target] under the asked name. */
        data class Rewrite(val target: String) : Decision()
    }

    enum class YoutubeMode(val value: String) {
        OFF("off"), MODERATE("moderate"), STRICT("strict");

        companion object {
            fun from(value: String?): YoutubeMode = values().firstOrNull { it.value == value } ?: MODERATE
        }
    }

    const val GOOGLE_SAFE = "forcesafesearch.google.com"
    const val YOUTUBE_STRICT = "restrict.youtube.com"
    const val YOUTUBE_MODERATE = "restrictmoderate.youtube.com"
    const val BING_STRICT = "strict.bing.com"
    const val DUCKDUCKGO_SAFE = "safe.duckduckgo.com"

    /** Google's search domains (Google's own SafeSearch guide lists them all; these are the ones people here use). */
    private val googleSuffixes = setOf(
        "com", "com.bd", "co.in", "com.pk", "lk", "com.np", "co.uk", "ca", "com.au",
        "ae", "com.sa", "com.qa", "com.kw", "com.om", "com.bh", "com.eg", "com.my",
        "co.id", "com.tr", "de", "fr", "it", "es", "nl", "ru", "co.jp", "com.sg",
        "co.za", "com.ng", "ie", "us", "com.mm", "com.af", "iq", "jo", "com.lb"
    )

    private val youtubeHosts = setOf(
        "www.youtube.com", "m.youtube.com", "youtube.com", "youtubei.googleapis.com",
        "youtube.googleapis.com", "www.youtube-nocookie.com"
    )

    /**
     * Encrypted DNS services: a browser or app using them would skip the
     * filter, so their names don't resolve. The family hosts people set as
     * Android's Private DNS stay reachable.
     */
    private val bypassDomains = listOf(
        "dns.google", "dns.google.com", "cloudflare-dns.com", "dns.quad9.net",
        "dns9.quad9.net", "dns10.quad9.net", "dns11.quad9.net", "doh.opendns.com",
        "dns.adguard.com", "dns.adguard-dns.com", "dns.nextdns.io", "doh.dns.sb",
        "dns.alidns.com", "doh.pub", "dns.twnic.tw", "doh.mullvad.net",
        "dns.mullvad.net", "dns.controld.com", "freedns.controld.com"
    )

    private val allowedFamilyHosts = setOf(
        "family.cloudflare-dns.com",
        "family-filter-dns.cleanbrowsing.org",
        "adult-filter-dns.cleanbrowsing.org"
    )

    /** Firefox turns its own DoH off when this name does not resolve. */
    const val FIREFOX_CANARY = "use-application-dns.net"

    fun decide(rawName: String, safeSearch: Boolean, youtube: YoutubeMode): Decision {
        val name = rawName.lowercase().trimEnd('.')
        if (name.isEmpty()) return Decision.Forward
        if (name == FIREFOX_CANARY) return Decision.NoSuchName
        if (name !in allowedFamilyHosts && bypassDomains.any { name == it || name.endsWith(".$it") }) {
            return Decision.Block
        }
        if (safeSearch) {
            if (isGoogleSearch(name)) return Decision.Rewrite(GOOGLE_SAFE)
            if (name == "bing.com" || name == "www.bing.com") return Decision.Rewrite(BING_STRICT)
            if (name == "duckduckgo.com" || name == "www.duckduckgo.com") return Decision.Rewrite(DUCKDUCKGO_SAFE)
        }
        if (youtube != YoutubeMode.OFF && name in youtubeHosts) {
            return Decision.Rewrite(if (youtube == YoutubeMode.STRICT) YOUTUBE_STRICT else YOUTUBE_MODERATE)
        }
        return Decision.Forward
    }

    private fun isGoogleSearch(name: String): Boolean {
        val rest = when {
            name.startsWith("www.google.") -> name.removePrefix("www.google.")
            name.startsWith("google.") -> name.removePrefix("google.")
            else -> return false
        }
        return rest in googleSuffixes
    }
}
