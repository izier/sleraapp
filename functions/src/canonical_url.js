const crypto = require("crypto");

const TRACKING_QUERY_PARAMS = new Set([
  "fbclid",
  "gclid",
  "dclid",
  "msclkid",
  "igsh",
  "igshid",
  "ig_rid",
  "si",
  "feature",
  "t",
  "s",
  "ref",
  "ref_src",
  "ref_url",
  "is_from_webapp",
  "sender_device",
  "sender_web_id",
  "share_id",
  "share_app_id",
  "share_author_id",
  "share_link_id",
  "_r",
  "_t",
  "tt_from",
  "u_code",
  "sec_uid",
  "app",
  "rdid",
  "mibextid",
  "fb_action_ids",
  "fb_action_types",
  "fb_source",
  "mc_cid",
  "mc_eid",
  "yclid",
  "spm",
  "scm",
]);

/**
 * Checks whether a URL query parameter is a known tracking parameter.
 * @param {string} key Parameter name.
 * @return {boolean}
 */
function isTrackingParam(key) {
  const lower = String(key || "").toLowerCase();
  return lower.startsWith("utm_") || TRACKING_QUERY_PARAMS.has(lower);
}

/**
 * Strips leading `www.`, `m.`, or `mobile.` prefixes when at least three labels remain.
 * @param {string} rawHost Lowercase hostname.
 * @return {string}
 */
function normalizeHost(rawHost) {
  const lower = String(rawHost || "").toLowerCase().trim();
  if (!lower) return "";
  const labels = lower.split(".");
  if (
    labels.length >= 3 &&
    (labels[0] === "www" || labels[0] === "m" || labels[0] === "mobile")
  ) {
    return labels.slice(1).join(".");
  }
  return lower;
}

/**
 * Collapses duplicate slashes and trims trailing slash for non-root paths.
 * @param {string} rawPath URL pathname.
 * @return {string}
 */
function normalizePath(rawPath) {
  if (!rawPath || rawPath === "/") return "";
  const collapsed = rawPath.replace(/\/+/g, "/");
  if (collapsed.length > 1 && collapsed.endsWith("/")) {
    return collapsed.substring(0, collapsed.length - 1);
  }
  return collapsed === "/" ? "" : collapsed;
}

/**
 * Rebuilds query string without tracking parameters, sorted deterministically.
 * @param {URLSearchParams} searchParams URL search params.
 * @return {string}
 */
function sortedCleanQuery(searchParams) {
  const grouped = new Map();
  for (const [k, v] of searchParams.entries()) {
    if (isTrackingParam(k)) continue;
    if (!grouped.has(k)) grouped.set(k, []);
    grouped.get(k).push(v);
  }
  if (grouped.size === 0) return "";

  const sortedKeys = Array.from(grouped.keys()).sort();
  const pairs = [];
  for (const key of sortedKeys) {
    const vals = grouped.get(key).slice().sort();
    for (const val of vals) {
      pairs.push(`${encodeURIComponent(key)}=${encodeURIComponent(val)}`);
    }
  }
  return pairs.join("&");
}

/**
 * Computes lowercase 64-character hex SHA-256 digest.
 * @param {string} value Input string.
 * @return {string}
 */
function sha256Hex(value) {
  return crypto.createHash("sha256").update(value, "utf8").digest("hex");
}

/**
 * Computes legacy SHA-256 hash matching historical parsed_cache keys.
 * @param {string} trimmedRaw Trimmed raw URL.
 * @return {string}
 */
function computeLegacyHash(trimmedRaw) {
  const lower = trimmedRaw.toLowerCase();
  const clipped = lower.length > 500 ? lower.substring(0, 500) : lower;
  return sha256Hex(clipped);
}

/**
 * Builds the canonical URL result object returned across normalization paths.
 * @param {string} rawUrl Original trimmed input URL.
 * @param {string} cleanSourceUrl Normalized clickable source URL.
 * @param {string} canonicalCacheKey Stable platform/URL cache key.
 * @param {string} legacyHash Historical raw URL SHA-256 hash.
 * @return {Object}
 */
function buildCanonicalResult(
    rawUrl,
    cleanSourceUrl,
    canonicalCacheKey,
    legacyHash,
) {
  return {
    rawUrl,
    cleanSourceUrl,
    canonicalUrl: cleanSourceUrl,
    canonicalCacheKey,
    cacheHash: sha256Hex(canonicalCacheKey),
    legacyHash,
  };
}

/**
 * Normalizes a recipe source URL into a stable cache key, hash, and clean URL.
 * Matches Dart's `canonicalizeRecipeUrl` byte-for-byte.
 *
 * @param {string} rawUrl Raw HTTP/HTTPS URL.
 * @return {Object|null}
 */
function canonicalizeRecipeUrl(rawUrl) {
  const trimmed = String(rawUrl || "").trim();
  if (!trimmed) return null;

  let uri;
  try {
    uri = new URL(trimmed);
  } catch (_) {
    return null;
  }

  const scheme = uri.protocol.replace(":", "").toLowerCase();
  if ((scheme !== "http" && scheme !== "https") || !uri.hostname) {
    return null;
  }

  const rawHost = uri.hostname.toLowerCase();
  const host = normalizeHost(rawHost);
  const cleanPath = normalizePath(uri.pathname);
  const cleanQuery = sortedCleanQuery(uri.searchParams);
  const querySuffix = cleanQuery ? `?${cleanQuery}` : "";
  const legacyHash = computeLegacyHash(trimmed);

  // 1. YouTube
  if (
    host === "youtu.be" ||
    host === "youtube.com" ||
    host === "youtube-nocookie.com" ||
    host.endsWith(".youtube.com")
  ) {
    let ytId = null;
    if (host === "youtu.be") {
      const segs = uri.pathname.split("/").filter(Boolean);
      const first = segs.length > 0 ? segs[0] : "";
      if (/^[A-Za-z0-9_-]{6,20}$/.test(first)) ytId = first;
    } else {
      const vParam = uri.searchParams.get("v");
      if (vParam && /^[A-Za-z0-9_-]{6,20}$/.test(vParam)) {
        ytId = vParam;
      } else {
        const match = uri.pathname.match(
            /^\/(?:embed|v|shorts|live)\/([A-Za-z0-9_-]{6,20})(?:\/|$)/i,
        );
        if (match) ytId = match[1];
      }
    }
    if (ytId) {
      return buildCanonicalResult(
          trimmed,
          `https://www.youtube.com/watch?v=${ytId}`,
          `youtube:${ytId}`,
          legacyHash,
      );
    }
  }

  // 2. Instagram
  if (
    host === "instagram.com" ||
    host === "instagr.am" ||
    host.endsWith(".instagram.com") ||
    host.endsWith(".instagr.am")
  ) {
    const directMatch = uri.pathname.match(
        /^\/(p|reel|reels|tv)\/([A-Za-z0-9_-]+)(?:\/|$)/i,
    );
    const userMatch = uri.pathname.match(
        /^\/([A-Za-z0-9._-]+)\/(p|reel|reels|tv)\/([A-Za-z0-9_-]+)(?:\/|$)/i,
    );
    let kind = "";
    let shortcode = "";
    if (directMatch) {
      kind = directMatch[1].toLowerCase();
      shortcode = directMatch[2];
    } else if (userMatch) {
      const seg = userMatch[1].toLowerCase();
      if (seg !== "share" && seg !== "accounts") {
        kind = userMatch[2].toLowerCase();
        shortcode = userMatch[3];
      }
    }
    if (shortcode) {
      const normalizedKind = kind === "reel" || kind === "reels" ? "reel" : "p";
      return buildCanonicalResult(
          trimmed,
          `https://www.instagram.com/${normalizedKind}/${shortcode}/`,
          `instagram:${shortcode}`,
          legacyHash,
      );
    }
  }

  // 3. TikTok
  if (host === "tiktok.com" || host.endsWith(".tiktok.com")) {
    const pathMatch = uri.pathname.match(
        /^\/(?:@[^/]+\/(?:video|photo)|v)\/(\d+)(?:\.html)?(?:\/|$)/i,
    );
    const qId = uri.searchParams.get("item_id");
    const tiktokId =
      (pathMatch && pathMatch[1]) ||
      (qId && /^\d+$/.test(qId) ? qId : "");
    if (
      tiktokId &&
      rawHost !== "vt.tiktok.com" &&
      rawHost !== "vm.tiktok.com"
    ) {
      return buildCanonicalResult(
          trimmed,
          `https://www.tiktok.com${cleanPath}`,
          `tiktok:${tiktokId}`,
          legacyHash,
      );
    }
  }

  // 4. X / Twitter
  if (
    host === "x.com" ||
    host === "twitter.com" ||
    host.endsWith(".twitter.com")
  ) {
    const match = uri.pathname.match(/\/status(?:es)?\/(\d+)(?:\/|$)/i);
    if (match && match[1]) {
      const tweetId = match[1];
      return buildCanonicalResult(
          trimmed,
          `https://x.com/i/status/${tweetId}`,
          `x:${tweetId}`,
          legacyHash,
      );
    }
  }

  // 5. Facebook
  if (host === "facebook.com" || host.endsWith(".facebook.com")) {
    const reelMatch = uri.pathname.match(/^\/(?:reel|videos)\/(\d+)(?:\/|$)/i);
    const userVideoMatch = uri.pathname.match(
        /^\/[^/]+\/videos\/(\d+)(?:\/|$)/i,
    );
    const watchV = uri.pathname.toLowerCase().startsWith("/watch") ?
      uri.searchParams.get("v") :
      null;
    const fbId =
      (reelMatch && reelMatch[1]) ||
      (userVideoMatch && userVideoMatch[1]) ||
      (watchV && /^\d+$/.test(watchV) ? watchV : "");
    if (fbId) {
      const cleanFbUrl = reelMatch ?
        `https://www.facebook.com/reel/${fbId}/` :
        `https://www.facebook.com${cleanPath}${querySuffix}`;
      return buildCanonicalResult(
          trimmed,
          cleanFbUrl,
          `facebook:${fbId}`,
          legacyHash,
      );
    }
  }

  // 6. Reddit
  if (
    host === "reddit.com" ||
    host.endsWith(".reddit.com") ||
    host === "redd.it"
  ) {
    let redditId = "";
    if (host === "redd.it") {
      const match = uri.pathname.match(/^\/([A-Za-z0-9]{5,12})\/?$/);
      if (match) redditId = match[1];
    } else {
      const match = uri.pathname.match(/\/comments\/([A-Za-z0-9]+)(?:\/|$)/i);
      if (match) redditId = match[1];
    }
    if (redditId) {
      const cleanReddit =
        host === "redd.it" ?
          `https://redd.it/${redditId}` :
          `https://www.reddit.com${cleanPath}`;
      return buildCanonicalResult(
          trimmed,
          cleanReddit,
          `reddit:${redditId.toLowerCase()}`,
          legacyHash,
      );
    }
  }

  // 7. Pinterest
  if (/^pinterest\.[a-z.]+$/.test(host)) {
    const match = uri.pathname.match(
        /^\/pin\/(?:[^/]+--)?(\d+)(?:\/|$)/i,
    );
    if (match && match[1]) {
      const pinId = match[1];
      return buildCanonicalResult(
          trimmed,
          `https://www.pinterest.com/pin/${pinId}/`,
          `pinterest:${pinId}`,
          legacyHash,
      );
    }
  }

  // 8. Vimeo
  if (host === "vimeo.com" || host === "player.vimeo.com") {
    const match = uri.pathname.match(/^(?:\/video)?\/(\d+)(?:\/|$)/);
    if (match && match[1]) {
      const vimeoId = match[1];
      return buildCanonicalResult(
          trimmed,
          `https://vimeo.com/${vimeoId}`,
          `vimeo:${vimeoId}`,
          legacyHash,
      );
    }
  }

  // 9. Generic Web URL / Unresolved Shortlink
  const portSuffix = uri.port ? `:${uri.port}` : "";
  const canonicalCacheKey = `https://${host}${portSuffix}${cleanPath}${querySuffix}`;
  const cleanSourceUrl = `${scheme}://${rawHost}${portSuffix}${cleanPath}${querySuffix}`;

  return buildCanonicalResult(
      trimmed,
      cleanSourceUrl,
      canonicalCacheKey,
      legacyHash,
  );
}

module.exports = {
  canonicalizeRecipeUrl,
  isTrackingParam,
  sha256Hex,
};
