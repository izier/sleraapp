const dns = require("dns").promises;
const net = require("net");
const axios = require("axios");

const BLOCKED_HOSTNAMES = new Set([
  "localhost",
  "metadata",
  "metadata.google.internal",
  "metadata.goog",
]);

/**
 * Checks whether an IPv4 address string falls in a loopback, private,
 * link-local, CGNAT, unspecified, multicast, or reserved range.
 * @param {string} ip IPv4 literal.
 * @return {boolean}
 */
function isDisallowedIpv4(ip) {
  const parts = ip.split(".").map((p) => Number(p));
  if (parts.length !== 4 || parts.some((n) => !Number.isInteger(n) || n < 0 || n > 255)) {
    return true;
  }
  const [a, b] = parts;
  if (a === 0 || a === 10 || a === 127) return true;
  if (a === 100 && b >= 64 && b <= 127) return true;
  if (a === 169 && b === 254) return true;
  if (a === 172 && b >= 16 && b <= 31) return true;
  if (a === 192 && b === 168) return true;
  if (a === 192 && b === 0 && parts[2] === 0) return true;
  if (a === 198 && (b === 18 || b === 19)) return true;
  if (a >= 224) return true;
  return false;
}

/**
 * Checks whether an IPv6 address string falls in a loopback, unspecified,
 * unique-local, link-local, multicast, or disallowed IPv4-mapped range.
 * @param {string} rawIp IPv6 literal (without brackets).
 * @return {boolean}
 */
function isDisallowedIpv6(rawIp) {
  const ip = rawIp.toLowerCase().split("%")[0];
  if (ip === "::" || ip === "::1") return true;

  // Handle dotted-quad IPv4-mapped/compatible forms (e.g. ::ffff:169.254.169.254)
  if (ip.includes(".")) {
    const lastColon = ip.lastIndexOf(":");
    const v4Part = lastColon >= 0 ? ip.slice(lastColon + 1) : ip;
    if (net.isIP(v4Part) === 4) {
      return isDisallowedIpv4(v4Part);
    }
    return true;
  }

  // Expand compressed :: form to 8 16-bit groups
  const halves = ip.split("::");
  if (halves.length > 2) return true;
  const left = halves[0] ? halves[0].split(":").filter(Boolean) : [];
  const right = halves.length === 2 && halves[1] ? halves[1].split(":").filter(Boolean) : [];
  const missing = 8 - left.length - right.length;
  if (halves.length === 2 && missing < 0) return true;
  if (halves.length === 1 && left.length !== 8) return true;
  const groups = halves.length === 2 ?
    [...left, ...Array(missing).fill("0"), ...right] :
    left;
  if (groups.length !== 8) return true;

  const first = parseInt(groups[0], 16);
  if (!Number.isFinite(first)) return true;

  // Unique local fc00::/7, link-local fe80::/10, multicast ff00::/8
  if ((first & 0xfe00) === 0xfc00) return true;
  if ((first & 0xffc0) === 0xfe80) return true;
  if ((first & 0xff00) === 0xff00) return true;

  // All-zero prefix or IPv4-mapped hex form ::ffff:xxxx:yyyy
  const zeroPrefix = groups.slice(0, 5).every((g) => parseInt(g, 16) === 0);
  const g5 = parseInt(groups[5], 16);
  if (zeroPrefix && (g5 === 0 || g5 === 0xffff)) {
    const g6 = parseInt(groups[6], 16);
    const g7 = parseInt(groups[7], 16);
    if (!Number.isFinite(g6) || !Number.isFinite(g7)) return true;
    const mappedV4 = `${(g6 >> 8) & 255}.${g6 & 255}.${(g7 >> 8) & 255}.${g7 & 255}`;
    return isDisallowedIpv4(mappedV4);
  }

  return false;
}

/**
 * Checks whether an IP address (v4 or v6) is disallowed for outbound scraping.
 * @param {string} ip IP literal.
 * @return {boolean}
 */
function isDisallowedIp(ip) {
  const version = net.isIP(ip);
  if (version === 4) return isDisallowedIpv4(ip);
  if (version === 6) return isDisallowedIpv6(ip);
  return true;
}

/**
 * Validates that a URL is strictly http/https, has no embedded credentials,
 * does not target localhost/metadata/internal hostnames, and resolves exclusively
 * to globally routable public IP addresses.
 * @param {string} rawUrl Candidate external URL.
 * @param {Function=} dnsLookup Optional DNS lookup override for testing.
 * @return {Promise<URL>} Validated URL instance.
 */
async function assertSafeExternalUrl(rawUrl, dnsLookup = dns.lookup) {
  if (typeof rawUrl !== "string" || !rawUrl.trim()) {
    throw new Error("invalid_or_disallowed_url");
  }
  let parsed;
  try {
    parsed = new URL(rawUrl.trim());
  } catch (_) {
    throw new Error("invalid_or_disallowed_url");
  }

  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    throw new Error("invalid_or_disallowed_url");
  }
  if (parsed.username || parsed.password) {
    throw new Error("invalid_or_disallowed_url");
  }

  const rawHost = parsed.hostname.toLowerCase().replace(/^\[|\]$/g, "").replace(/\.$/, "");
  if (!rawHost) {
    throw new Error("invalid_or_disallowed_url");
  }
  if (
    BLOCKED_HOSTNAMES.has(rawHost) ||
    rawHost.endsWith(".localhost") ||
    rawHost.endsWith(".local") ||
    rawHost.endsWith(".internal")
  ) {
    throw new Error("invalid_or_disallowed_url");
  }

  if (net.isIP(rawHost) !== 0) {
    if (isDisallowedIp(rawHost)) {
      throw new Error("invalid_or_disallowed_url");
    }
    return parsed;
  }

  let records;
  try {
    records = await dnsLookup(rawHost, {all: true, verbatim: true});
  } catch (_) {
    throw new Error("invalid_or_disallowed_url");
  }

  const list = Array.isArray(records) ? records : [records];
  if (list.length === 0) {
    throw new Error("invalid_or_disallowed_url");
  }
  for (const record of list) {
    const addr = record && typeof record.address === "string" ? record.address : "";
    if (!addr || isDisallowedIp(addr)) {
      throw new Error("invalid_or_disallowed_url");
    }
  }

  return parsed;
}

/**
 * Performs an HTTP GET with SSRF protection on the initial URL and every
 * redirect hop (never letting Axios follow redirects blindly).
 * @param {string} rawUrl Starting URL.
 * @param {Object=} config Axios request config.
 * @param {Object=} deps Optional test overrides ({httpClient, dnsLookup}).
 * @return {Promise<Object>} Axios response.
 */
async function safeAxiosGet(rawUrl, config = {}, deps = {}) {
  const httpClient = deps.httpClient || axios;
  const dnsLookup = deps.dnsLookup || dns.lookup;
  const maxRedirects =
    typeof config.maxRedirects === "number" && config.maxRedirects >= 0 ?
      config.maxRedirects :
      5;
  const userValidateStatus =
    typeof config.validateStatus === "function" ? config.validateStatus : null;

  let currentUrl = rawUrl;
  for (let hop = 0; hop <= maxRedirects; hop++) {
    const validated = await assertSafeExternalUrl(currentUrl, dnsLookup);
    const reqConfig = {
      ...config,
      maxRedirects: 0,
      validateStatus: (s) =>
        (s >= 300 && s < 400) ||
        (userValidateStatus ? userValidateStatus(s) : (s >= 200 && s < 300)),
    };
    const res = await httpClient.get(validated.toString(), reqConfig);
    const status = Number(res && res.status);
    const location = res && res.headers && res.headers.location;
    const isRedirect = status >= 300 && status < 400 && typeof location === "string" && location.trim();

    if (!isRedirect) {
      return res;
    }

    if (res.data && typeof res.data.destroy === "function") {
      res.data.destroy();
    }
    if (hop === maxRedirects) {
      throw new Error("too_many_redirects");
    }
    currentUrl = new URL(location.trim(), validated).toString();
  }

  throw new Error("too_many_redirects");
}

module.exports = {
  isDisallowedIpv4,
  isDisallowedIpv6,
  isDisallowedIp,
  assertSafeExternalUrl,
  safeAxiosGet,
};
