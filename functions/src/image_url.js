/**
 * Normalizes an image URL to its canonical identity by stripping common
 * resize/crop query parameters and WordPress dimension suffixes.
 *
 * @param {string} rawUrl Candidate image URL.
 * @return {string}
 */
function canonicalImageIdentity(rawUrl) {
  const cleaned = String(rawUrl || "").trim();
  if (!cleaned) return "";
  try {
    const parsed = new URL(cleaned);
    const stripParams = [
      "resize",
      "w",
      "h",
      "fit",
      "quality",
      "q",
      "ssl",
      "strip",
      "crop",
      "auto",
    ];
    for (const key of stripParams) {
      parsed.searchParams.delete(key);
    }
    parsed.pathname = parsed.pathname.replace(
        /-\d+x\d+(?=\.(?:jpe?g|png|webp|avif|gif)$)/i,
        "",
    );
    return parsed.toString();
  } catch (_) {
    return cleaned;
  }
}

/**
 * Deduplicates image URLs by canonical identity, preferring unresized URLs
 * and excluding any URL matching an identity in `excludeUrls`.
 *
 * @param {Array<string>} urls Candidate image URLs.
 * @param {Array<string>=} excludeUrls Optional URLs whose canonical identities should be excluded.
 * @return {Array<string>}
 */
function dedupeCanonicalImageUrls(urls, excludeUrls = []) {
  if (!Array.isArray(urls)) return [];
  const excludedIdentities = new Set();
  if (Array.isArray(excludeUrls)) {
    for (const rawExclude of excludeUrls) {
      const cleaned = String(rawExclude || "").trim();
      if (!cleaned) continue;
      const identity = canonicalImageIdentity(cleaned);
      if (identity) {
        excludedIdentities.add(identity);
      }
    }
  }

  const byIdentity = new Map();
  for (const raw of urls) {
    const url = String(raw || "").trim();
    if (!url || !/^https?:\/\//i.test(url)) continue;
    const identity = canonicalImageIdentity(url);
    if (!identity || excludedIdentities.has(identity)) continue;
    const existing = byIdentity.get(identity);
    if (!existing) {
      byIdentity.set(identity, url);
    } else if (url === identity && existing !== identity) {
      byIdentity.set(identity, url);
    }
  }
  return Array.from(byIdentity.values());
}

module.exports = {
  canonicalImageIdentity,
  dedupeCanonicalImageUrls,
};
