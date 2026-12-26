const {onRequest} = require("firebase-functions/v2/https");
const {GoogleGenerativeAI} = require("@google/generative-ai");
const {GoogleAIFileManager} = require("@google/generative-ai/server");
const axios = require("axios");
const cheerio = require("cheerio");
const fs = require("fs");
const path = require("path");
const os = require("os");

const {YoutubeTranscript} = require("youtube-transcript");
const {db, Timestamp, logger, geminiApiKey, verifyServerAuth} = require("./config");
const {canonicalizeRecipeUrl} = require("./canonical_url");
const {
  canonicalImageIdentity,
  dedupeCanonicalImageUrls,
} = require("./image_url");
const {runWithModelFallback} = require("./ai_models");
const {assertSafeExternalUrl, safeAxiosGet} = require("./url_safety");
const {consumeOrSpendAiCredit, refundServerSpentAiCredit} = require("./ai_credits");
const {isAnonymousGuestToken} = require("./guest");

const INSUFFICIENT_REASON =
  "This source does not provide enough readable recipe evidence.";
const MAX_MEDIA_UPLOAD_BYTES = 95 * 1024 * 1024;
const MAX_INLINE_IMAGE_BYTES = 4 * 1024 * 1024;
const MAX_INLINE_IMAGES = 6;
const MAX_FILE_POLL_MS = 120000;

const HONEST_SCRAPER_USER_AGENT = "SleraRecipeImporter/1.0 (+https://slera.app)";
const BROWSER_USER_AGENT =
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
  "AppleWebKit/537.36 (KHTML, like Gecko) " +
  "Chrome/131.0.0.0 Safari/537.36";

const MOBILE_USER_AGENT =
  "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) " +
  "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1";

const SYSTEM_PROMPT = `
You are a precision universal recipe parser for the SLERA app.
Your goal is to extract a complete, accurate recipe from ANY provided evidence:
video, audio, images/carousel slides, PDFs, webpages, social posts, transcripts, or plain text.

CRITICAL RULES:
1. EVIDENCE ONLY: Use only the collected evidence from the source:
   attached video/audio, attached images/slides, attached PDF, transcript/captions,
   title, author, description/caption, visible page text, recipe JSON-LD, or scraped images.
2. NO HALLUCINATION: Never invent ingredients, quantities, steps, cook times,
   temperatures, yields, servings, tags, or details that are not clearly
   present in the evidence.
3. NO INTERNAL KNOWLEDGE: Do not recognize a title or URL and fill in missing
   recipe details from memory.
4. UNIFORM JSON: Return ONLY valid JSON. No markdown fences, no commentary.
5. IF INSUFFICIENT: If ingredients and steps are not clearly present across all
   attached media and text evidence, return:
   {
     "needsMoreContent": true,
     "reason": "This source does not provide enough readable recipe evidence."
   }
6. SHORT VIDEO & MULTIMODAL RULE: YouTube Shorts, TikToks, Reels, Facebook Videos,
   X/Twitter clips, Reddit clips, Pinterest video pins, Vimeo/Dailymotion videos,
   carousel photo slideshows, recipe infographics, audio clips, and PDFs are all valid.
   Do not reject short videos or image slideshows. If ingredients and steps are visible
   on screen, spoken in audio, written in slides/images, captioned, or described, extract them.
7. VIDEO & AUDIO INSPECTION RULE: When a video or audio file is attached, carefully
   inspect EVERY frame, on-screen text overlay, ingredient shot, measurement graphic,
   spoken narration, timer cue, and cooking action. Extract everything visible or audible.
8. IMAGE / CAROUSEL / PDF RULE: When images or a PDF are attached, read ALL text
   across every slide/page in order (ingredient lists, steps, tips, serving sizes).
9. TIMESTAMPS & STEP CLIPS: For video sources or timestamped transcripts (e.g. [42s]),
   populate each step's "videoTimestamp" (clip start) and "videoEndTimestamp" (clip end)
   strictly as TOTAL INTEGER SECONDS (MM * 60 + SS, e.g. 6:08 -> 368, 1:05 -> 65; NEVER
   drop the colon like 608 or 105) whenever the evidence supports it.
   Every timestamped step MUST progress chronologically through the video and satisfy
   0 <= videoTimestamp < videoDurationSeconds, and when videoEndTimestamp is provided
   satisfy videoTimestamp < videoEndTimestamp <= videoDurationSeconds (or null when end
   time is unknown). Do not invent timestamps. For plain text or image-only recipes
   without a video timeline, leave both null. Write concise, paraphrased functional cooking steps
   (do not copy verbatim blog stories or prose).
10. IMAGES: Extract the primary finished dish hero image into "mainImageUrl".
    Extract other high-level finished dish images into root-level "imageUrls".
    Extract step-by-step preparation or cooking instruction images strictly into
    their respective step's "imageUrls" array. Do NOT duplicate step-by-step
    images into root-level "imageUrls" or "mainImageUrl".
    Only use real HTTP/HTTPS image URLs found in the evidence. Do not invent URLs.
11. TIMERS: Parse cooking/waiting durations into "timers" as integer seconds.
    Detect both English (hours, mins, sec) and Indonesian (jam, menit, detik).
    For ranges (e.g. 2-3 mins), use the upper bound.
12. PRESERVE SOURCE LANGUAGE & UNITS: Never translate recipe content. Keep author's
    exact units verbatim (e.g. sdm, sdt, gr, kg, siung, lembar, butir, bks, cup, tbsp).
    For "to taste" / "secukupnya" / unspecified quantity, use quantity: 0.0 and
    unit: "secukupnya" or "to taste".
13. CANONICAL INGREDIENT ID: For every ingredient, provide an English snake_case
    singular "ingredientId" (e.g. "garlic", "shallot", "chicken_breast", "soy_sauce").
14. INGREDIENT COMPLETENESS: Extract every ingredient clearly present in the
    evidence. Do not omit spices, sauces, oils, garnish, or seasonings.
15. VARIATION PRIORITY: Parse the exact recipe variation from the evidence.
    Never replace it with a classic/original version from memory.
16. MULTI-RECIPE COMPILATION RULE: If the video, audio, slides, or webpage clearly
    teaches MULTIPLE DISTINCT standalone recipes (for example "3 Chicken Marinades",
    "5 Easy Meal Prep Recipes"), extract EVERY distinct recipe as its own separate
    entry inside the top-level "recipes" array, each with its own title, description,
    servings, ingredients, steps (with its own videoTimestamp/videoEndTimestamp segment),
    and tags, and leave top-level "ingredients": [] and "steps": [] empty to preserve
    output budget. If the source teaches ONE recipe (including components like cake + frosting),
    include only that single recipe in "recipes" (and mirror its fields at top level).
17. NUTRITION: When explicit nutrition facts OR clear ingredient quantities and
    servings are present in the evidence, populate optional "nutrition" per serving
    ("calories" kcal, "protein"/"carbohydrates"/"fat"/"fiber" g, "sodium" mg,
    "basis": "per_serving", "source": "ai_estimate", "confidence": "high"|"medium"|"low").
    Otherwise set "nutrition": null. Never invent impossible numbers.

JSON SCHEMA:
{
  "needsMoreContent": false,
  "recipes": [
    {
      "title": "",
      "sourceAuthor": "",
      "description": "",
      "mainImageUrl": "",
      "imageUrls": [],
      "videoUrl": "",
      "servings": 1,
      "portionSize": null,
      "notes": null,
      "nutrition": {
        "calories": 0.0,
        "protein": 0.0,
        "carbohydrates": 0.0,
        "fat": 0.0,
        "fiber": 0.0,
        "sodium": 0.0,
        "basis": "per_serving",
        "source": "ai_estimate",
        "confidence": "medium"
      },
      "ingredients": [
        {
          "name": "",
          "quantity": 0.0,
          "unit": "",
          "note": "",
          "ingredientId": ""
        }
      ],
      "steps": [
        {
          "instruction": "",
          "timers": [],
          "imageUrls": [],
          "videoUrls": [],
          "videoTimestamp": null,
          "videoEndTimestamp": null
        }
      ],
      "originalLanguage": "en",
      "tags": []
    }
  ],
  "title": "",
  "sourceAuthor": "",
  "description": "",
  "mainImageUrl": "",
  "imageUrls": [],
  "videoUrl": "",
  "servings": 1,
  "portionSize": null,
  "notes": null,
  "nutrition": null,
  "ingredients": [],
  "steps": [],
  "originalLanguage": "en",
  "tags": []
}
`;

/**
 * @param {string=} reason User-facing explanation.
 * @param {Object=} extra Optional extra response fields (e.g., fallbackMode).
 * @return {Object}
 */
function needsMoreContent(reason = INSUFFICIENT_REASON, extra = null) {
  return Object.assign(
      {
        needsMoreContent: true,
        reason,
      },
      extra && typeof extra === "object" ? extra : {},
  );
}

/**
 * @param {string} text Raw Gemini response text.
 * @return {string} JSON object text.
 */
function cleanGeminiJson(text) {
  const cleaned = String(text || "")
      .replace(/```json/gi, "")
      .replace(/```/g, "")
      .trim();

  const start = cleaned.indexOf("{");
  const end = cleaned.lastIndexOf("}");

  if (start === -1 || end === -1 || end <= start) {
    throw new Error("Gemini response did not contain a JSON object.");
  }

  return cleaned.substring(start, end + 1);
}

/**
 * Checks whether a parsed recipe object has non-empty ingredients and steps.
 * @param {*} value Candidate recipe payload.
 * @return {boolean}
 */
function isSingleRecipePayload(value) {
  return Boolean(
      value &&
      typeof value === "object" &&
      Array.isArray(value.ingredients) &&
      value.ingredients.length > 0 &&
      Array.isArray(value.steps) &&
      value.steps.length > 0,
  );
}

/**
 * Extracts all valid recipe objects from either `value.recipes` or top-level
 * fields while preserving backwards compatibility.
 *
 * @param {*} value Parsed response object.
 * @return {Array<Object>}
 */
function extractRecipeItems(value) {
  if (!value || value.needsMoreContent === true) return [];
  const items = [];
  if (Array.isArray(value.recipes)) {
    for (const entry of value.recipes) {
      if (isSingleRecipePayload(entry)) {
        items.push(entry);
      }
    }
  }
  if (items.length === 0 && isSingleRecipePayload(value)) {
    items.push(value);
  }
  return items;
}

/**
 * @param {*} value Parsed response object.
 * @return {boolean}
 */
function hasRecipeResult(value) {
  return Boolean(
      value &&
      value.needsMoreContent !== true &&
      extractRecipeItems(value).length > 0,
  );
}

/**
 * @param {string} text HTML-ish text.
 * @return {string}
 */
function decodeHtmlEntities(text) {
  return String(text || "")
      .replace(/&amp;/g, "&")
      .replace(/&lt;/g, "<")
      .replace(/&gt;/g, ">")
      .replace(/&quot;/g, "\"")
      .replace(/&#39;/g, "'")
      .replace(/&#x27;/g, "'")
      .replace(/&apos;/g, "'")
      .replace(/&nbsp;/g, " ")
      .replace(/&#160;/g, " ")
      .replace(/&rsquo;/g, "'")
      .replace(/&lsquo;/g, "'")
      .replace(/&rdquo;/g, "\"")
      .replace(/&ldquo;/g, "\"")
      .replace(/&mdash;/g, "-")
      .replace(/&ndash;/g, "-")
      .replace(/&frac12;/g, "1/2")
      .replace(/&frac14;/g, "1/4")
      .replace(/&frac34;/g, "3/4")
      .replace(/&#(\d+);/g, (m, code) => {
        const n = parseInt(code, 10);
        return Number.isFinite(n) ? String.fromCharCode(n) : m;
      })
      .replace(/&#x([0-9a-fA-F]+);/g, (m, hex) => {
        const n = parseInt(hex, 16);
        return Number.isFinite(n) ? String.fromCharCode(n) : m;
      });
}

/**
 * Strips inline HTML tags and decodes HTML entities cleanly.
 *
 * @param {string} text Raw text or HTML fragment.
 * @return {string}
 */
function stripHtmlToPlainText(text) {
  return decodeHtmlEntities(
      String(text || "")
          .replace(/<br\s*\/?>/gi, "\n")
          .replace(/<\/(?:p|div|li|h[1-6])>/gi, "\n")
          .replace(/<[^>]*>/g, " "),
  )
      .replace(/[ \t]+/g, " ")
      .replace(/\n\s+/g, "\n")
      .replace(/\n{3,}/g, "\n\n")
      .trim();
}

/**
 * Deduplicates an array of strings while preserving order.
 *
 * @param {Array<string>} list Input array.
 * @return {Array<string>}
 */
function dedupeStrings(list) {
  if (!Array.isArray(list)) return [];
  const seen = new Set();
  const out = [];
  for (const item of list) {
    if (typeof item !== "string") continue;
    const trimmed = item.trim();
    if (!trimmed) continue;
    const key = trimmed.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    out.push(trimmed);
  }
  return out;
}

/**
 * Extracts a balanced JSON object that appears after a marker.
 * Safer than a simple non-greedy regex for ytInitialPlayerResponse.
 *
 * @param {string} html Page HTML.
 * @param {string} marker JS variable marker.
 * @return {Object|null}
 */
function extractJsonAfterMarker(html, marker) {
  const markerIndex = html.indexOf(marker);
  if (markerIndex === -1) return null;

  const start = html.indexOf("{", markerIndex);
  if (start === -1) return null;

  let depth = 0;
  let inString = false;
  let escape = false;

  for (let i = start; i < html.length; i++) {
    const char = html[i];

    if (escape) {
      escape = false;
      continue;
    }

    if (char === "\\") {
      escape = true;
      continue;
    }

    if (char === "\"") {
      inString = !inString;
      continue;
    }

    if (inString) continue;

    if (char === "{") depth++;
    if (char === "}") depth--;

    if (depth === 0) {
      const json = html.substring(start, i + 1);
      try {
        return JSON.parse(json);
      } catch (_) {
        return null;
      }
    }
  }

  return null;
}

/**
 * Parses WebVTT or SRT subtitle text into a compact `[Xs] text` transcript.
 *
 * @param {string} rawSubtitle Raw VTT/SRT content.
 * @return {string}
 */
function parseSubtitleTextToTranscript(rawSubtitle) {
  if (!rawSubtitle || typeof rawSubtitle !== "string") return "";
  const lines = rawSubtitle.replace(/\r\n/g, "\n").split("\n");
  const out = [];
  let currentSec = null;
  let buffer = [];

  const flush = () => {
    const text = decodeHtmlEntities(buffer.join(" "))
        .replace(/<[^>]+>/g, " ")
        .replace(/\s+/g, " ")
        .trim();
    if (text) {
      const line = currentSec !== null ? `[${currentSec}s] ${text}` : text;
      if (out.length === 0 || out[out.length - 1] !== line) {
        out.push(line);
      }
    }
    buffer = [];
  };

  const timeRegex =
    /(?:(\d{1,2}):)?(\d{1,2}):(\d{2})[.,]\d{1,3}\s*-->\s*(?:(\d{1,2}):)?(\d{1,2}):(\d{2})[.,]\d{1,3}/;

  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!line) {
      flush();
      continue;
    }
    if (
      /^WEBVTT/i.test(line) ||
      /^NOTE\b/i.test(line) ||
      /^STYLE\b/i.test(line) ||
      /^\d+$/.test(line)
    ) {
      continue;
    }
    const timeMatch = line.match(timeRegex);
    if (timeMatch) {
      flush();
      const hours = timeMatch[1] ? parseInt(timeMatch[1], 10) : 0;
      const mins = parseInt(timeMatch[2], 10) || 0;
      const secs = parseInt(timeMatch[3], 10) || 0;
      currentSec = hours * 3600 + mins * 60 + secs;
      continue;
    }
    buffer.push(line);
  }
  flush();

  return out.join("\n").trim();
}

/**
 * @param {string} baseUrl Caption track URL.
 * @return {Promise<string>}
 */
async function fetchCaptionTrackText(baseUrl) {
  const url = new URL(baseUrl);

  if (!url.searchParams.has("fmt")) {
    url.searchParams.set("fmt", "json3");
  }

  const response = await axios.get(url.toString(), {
    timeout: 10000,
    headers: {
      "User-Agent": BROWSER_USER_AGENT,
      "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
    },
  });

  const data = response.data;

  if (data && typeof data === "object" && Array.isArray(data.events)) {
    const lines = [];

    for (const event of data.events) {
      if (!Array.isArray(event.segs)) continue;

      const text = event.segs
          .map((seg) => (seg && seg.utf8 ? seg.utf8 : ""))
          .join("")
          .replace(/\s+/g, " ")
          .trim();
      if (!text) continue;

      if (typeof event.tStartMs === "number" && event.tStartMs >= 0) {
        const startSec = Math.floor(event.tStartMs / 1000);
        lines.push(`[${startSec}s] ${text}`);
      } else {
        lines.push(text);
      }
    }

    return lines.join("\n").trim();
  }

  const rawString = String(data || "");
  if (/-->/.test(rawString)) {
    return parseSubtitleTextToTranscript(rawString);
  }

  return decodeHtmlEntities(rawString)
      .replace(/<text[^>]*>/g, " ")
      .replace(/<\/text>/g, "\n")
      .replace(/<[^>]*>/g, "")
      .replace(/\s+/g, " ")
      .trim();
}

/**
 * Parses an ISO-8601 duration string (e.g. "PT4M12S") into integer seconds.
 * @param {string|null|undefined} iso ISO-8601 duration string.
 * @return {number|null}
 */
function parseIsoDurationSeconds(iso) {
  if (typeof iso !== "string" || !iso.trim()) return null;
  const match = iso.trim().match(/^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$/i);
  if (!match) return null;
  const hours = Number(match[1] || 0);
  const minutes = Number(match[2] || 0);
  const seconds = Number(match[3] || 0);
  const total = hours * 3600 + minutes * 60 + seconds;
  return Number.isFinite(total) && total > 0 ? total : null;
}

/**
 * Extracts positive duration in integer seconds from a YouTube player payload.
 *
 * @param {*} playerPayload Parsed Innertube or ytInitialPlayerResponse object.
 * @return {number|null}
 */
function extractDurationFromPlayerPayload(playerPayload) {
  if (!playerPayload || typeof playerPayload !== "object") return null;

  const details = playerPayload.videoDetails;
  if (details && typeof details === "object") {
    const len = Number(details.lengthSeconds);
    if (Number.isFinite(len) && len > 0) {
      return Math.floor(len);
    }
  }

  const micro =
    playerPayload.microformat &&
    playerPayload.microformat.playerMicroformatRenderer;
  if (micro && typeof micro === "object") {
    const len = Number(micro.lengthSeconds);
    if (Number.isFinite(len) && len > 0) {
      return Math.floor(len);
    }
  }

  const streaming = playerPayload.streamingData;
  if (streaming && typeof streaming === "object") {
    const formats = []
        .concat(Array.isArray(streaming.formats) ? streaming.formats : [])
        .concat(
          Array.isArray(streaming.adaptiveFormats) ?
            streaming.adaptiveFormats :
            [],
        );
    for (const fmt of formats) {
      const ms = Number(fmt && fmt.approxDurationMs);
      if (Number.isFinite(ms) && ms > 0) {
        return Math.ceil(ms / 1000);
      }
    }
  }

  return null;
}

/**
 * Fetches YouTube video metadata and resolves `durationSeconds` via watch HTML
 * followed by a multi-client fallback chain (`ANDROID`, `WEB`,
 * `TVHTML5_SIMPLY_EMBEDDED_PLAYER`, `/embed/` HTML, and optional `YOUTUBE_API_KEY`).
 *
 * @param {string} videoId YouTube video ID.
 * @param {Object=} deps Optional injectable dependencies for unit tests.
 * @return {Promise<Object>}
 */
async function fetchYouTubeMetadataHtmlFallback(videoId, deps = {}) {
  const httpClient = (deps && deps.httpClient) || axios;
  const envApiKey =
    deps && deps.youtubeApiKey !== undefined ?
      deps.youtubeApiKey :
      process.env.YOUTUBE_API_KEY;

  const details = {
    title: "",
    author: "",
    shortDescription: "",
  };
  let transcript = "";
  let durationSeconds = null;

  const mergeDetails = (candidate) => {
    if (!candidate || typeof candidate !== "object") return;
    if (!details.title && candidate.title) {
      details.title = String(candidate.title);
    }
    if (!details.author && candidate.author) {
      details.author = String(candidate.author);
    }
    if (!details.shortDescription && candidate.shortDescription) {
      details.shortDescription = String(candidate.shortDescription);
    }
  };

  // Strategy 0: Standard watch page HTML + captionTracks
  try {
    const response = await httpClient.get(
        `https://www.youtube.com/watch?v=${videoId}`,
        {
          timeout: 15000,
          headers: {
            "User-Agent": BROWSER_USER_AGENT,
            "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
            "Cookie": "CONSENT=YES+cb.20210328-17-p0.en+FX+999",
          },
        },
    );

    const html =
      response && typeof response.data === "string" ? response.data : "";
    const playerResponse =
      extractJsonAfterMarker(html, "ytInitialPlayerResponse") || {};
    mergeDetails(playerResponse.videoDetails);

    const captions = playerResponse.captions;
    const renderer = captions ?
      captions.playerCaptionsTracklistRenderer :
      null;
    const tracks = renderer && Array.isArray(renderer.captionTracks) ?
      renderer.captionTracks :
      [];

    if (tracks.length > 0) {
      const chosenTrack =
        tracks.find((t) => t.languageCode === "id") ||
        tracks.find((t) => t.vssId && String(t.vssId).includes(".id")) ||
        tracks.find((t) => t.languageCode === "en") ||
        tracks.find((t) => t.kind === "asr") ||
        tracks[0];

      if (chosenTrack && chosenTrack.baseUrl) {
        try {
          transcript = await fetchCaptionTrackText(chosenTrack.baseUrl);
          logger.info(
              "HTML captionTrack fetched " + transcript.length + " chars.",
          );
        } catch (captionError) {
          logger.warn("Failed to fetch captionTrack", {
            message: captionError.message,
          });
        }
      }
    }

    durationSeconds = extractDurationFromPlayerPayload(playerResponse);
    if (!durationSeconds && html) {
      const approxMatch = html.match(/"approxDurationMs"\s*:\s*"(\d+)"/);
      if (approxMatch) {
        const ms = Number(approxMatch[1]);
        if (Number.isFinite(ms) && ms > 0) {
          durationSeconds = Math.ceil(ms / 1000);
        }
      }
      if (!durationSeconds) {
        const metaMatch = html.match(
            /<meta[^>]+itemprop=["']duration["'][^>]+content=["']([^"']+)["']/i,
        );
        if (metaMatch) {
          durationSeconds = parseIsoDurationSeconds(metaMatch[1]);
        }
      }
    }
  } catch (error) {
    logger.warn("HTML fallback for YouTube watch page failed", {
      message: error && error.message ? error.message : String(error),
    });
  }

  // Innertube multi-client fallbacks: ANDROID -> WEB -> TVHTML5_SIMPLY_EMBEDDED_PLAYER
  const innertubeClients = [
    {
      name: "ANDROID",
      body: {
        videoId,
        context: {
          client: {
            clientName: "ANDROID",
            clientVersion: "19.09.37",
          },
        },
      },
      headers: {
        "Content-Type": "application/json",
        "User-Agent": "com.google.android.youtube/19.09.37 (Linux; U; Android 11) gzip",
      },
    },
    {
      name: "WEB",
      body: {
        videoId,
        context: {
          client: {
            clientName: "WEB",
            clientVersion: "2.20241126.01.00",
          },
        },
      },
      headers: {
        "Content-Type": "application/json",
        "User-Agent": BROWSER_USER_AGENT,
      },
    },
    {
      name: "TVHTML5_SIMPLY_EMBEDDED_PLAYER",
      body: {
        videoId,
        context: {
          client: {
            clientName: "TVHTML5_SIMPLY_EMBEDDED_PLAYER",
            clientVersion: "2.0",
          },
          thirdParty: {
            embedUrl: "https://www.youtube.com/",
          },
        },
      },
      headers: {
        "Content-Type": "application/json",
        "User-Agent": BROWSER_USER_AGENT,
      },
    },
  ];

  for (const clientCfg of innertubeClients) {
    if (durationSeconds && durationSeconds > 0) break;
    try {
      const innertubeRes = await httpClient.post(
          "https://www.youtube.com/youtubei/v1/player",
          clientCfg.body,
          {
            timeout: 8000,
            headers: clientCfg.headers,
          },
      );
      const data = innertubeRes && innertubeRes.data;
      if (data && typeof data === "object") {
        mergeDetails(data.videoDetails);
        const extracted = extractDurationFromPlayerPayload(data);
        if (extracted && extracted > 0) {
          durationSeconds = extracted;
        }
      }
    } catch (innertubeErr) {
      logger.warn(`YouTube ${clientCfg.name} innertube duration fallback failed`, {
        message: innertubeErr && innertubeErr.message ?
          innertubeErr.message :
          String(innertubeErr),
      });
    }
  }

  // Fallback 3: YouTube embed HTML page
  if (!durationSeconds) {
    try {
      const embedRes = await httpClient.get(
          `https://www.youtube.com/embed/${videoId}`,
          {
            timeout: 8000,
            headers: {
              "User-Agent": BROWSER_USER_AGENT,
              "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
            },
          },
      );
      const embedHtml =
        embedRes && typeof embedRes.data === "string" ? embedRes.data : "";
      if (embedHtml) {
        const embedPlayer =
          extractJsonAfterMarker(embedHtml, "ytInitialPlayerResponse") || {};
        mergeDetails(embedPlayer.videoDetails);
        durationSeconds = extractDurationFromPlayerPayload(embedPlayer);
        if (!durationSeconds) {
          const lenMatch = embedHtml.match(/"lengthSeconds"\s*:\s*"(\d+)"/);
          if (lenMatch) {
            const len = Number(lenMatch[1]);
            if (Number.isFinite(len) && len > 0) {
              durationSeconds = Math.floor(len);
            }
          }
        }
        if (!durationSeconds) {
          const approxMatch = embedHtml.match(/"approxDurationMs"\s*:\s*"(\d+)"/);
          if (approxMatch) {
            const ms = Number(approxMatch[1]);
            if (Number.isFinite(ms) && ms > 0) {
              durationSeconds = Math.ceil(ms / 1000);
            }
          }
        }
      }
    } catch (embedErr) {
      logger.warn("YouTube embed duration fallback failed", {
        message: embedErr && embedErr.message ? embedErr.message : String(embedErr),
      });
    }
  }

  // Fallback 4: Optional YouTube Data API v3 (only if YOUTUBE_API_KEY is configured)
  const trimmedApiKey = typeof envApiKey === "string" ? envApiKey.trim() : "";
  if (!durationSeconds && trimmedApiKey) {
    try {
      const apiUrl =
        "https://www.googleapis.com/youtube/v3/videos" +
        `?part=contentDetails&id=${encodeURIComponent(videoId)}` +
        `&key=${encodeURIComponent(trimmedApiKey)}`;
      const apiRes = await httpClient.get(apiUrl, {timeout: 8000});
      const items =
        apiRes && apiRes.data && Array.isArray(apiRes.data.items) ?
          apiRes.data.items :
          [];
      const isoDuration =
        items[0] &&
        items[0].contentDetails &&
        items[0].contentDetails.duration;
      const parsedIso = parseIsoDurationSeconds(isoDuration);
      if (parsedIso && parsedIso > 0) {
        durationSeconds = parsedIso;
      }
    } catch (apiErr) {
      logger.warn("YouTube Data API duration fallback failed", {
        status:
          apiErr && apiErr.response && apiErr.response.status ?
            apiErr.response.status :
            undefined,
      });
    }
  }

  return {
    title: details.title || "",
    author: details.author || "",
    description: details.shortDescription || "",
    transcript,
    durationSeconds:
      typeof durationSeconds === "number" && durationSeconds > 0 ?
        Math.floor(durationSeconds) :
        null,
  };
}

/**
 * @param {string} url YouTube URL.
 * @return {Promise<Object>}
 */
async function fetchYouTubeOEmbed(url) {
  const response = await axios.get("https://www.youtube.com/oembed", {
    params: {
      url,
      format: "json",
    },
    timeout: 10000,
  });

  return response.data;
}

/**
 * @param {PromiseSettledResult<*>} result Result.
 * @return {string}
 */
function extractYoutubeTranscriptPackageText(result) {
  if (
    result.status !== "fulfilled" ||
    !Array.isArray(result.value) ||
    result.value.length === 0
  ) {
    return "";
  }

  const items = result.value.filter(
      (item) => item && typeof item.text === "string" && item.text.trim(),
  );
  if (items.length === 0) return "";

  const durations = items
      .map((item) => Number(item.duration))
      .filter((d) => Number.isFinite(d) && d > 0);
  const offsets = items
      .map((item) => Number(item.offset))
      .filter((o) => Number.isFinite(o) && o >= 0);
  // youtube-transcript emits milliseconds for srv3 XML and seconds for classic XML.
  const avgDuration = durations.length > 0 ?
    durations.reduce((sum, val) => sum + val, 0) / durations.length :
    0;
  const maxOffset = offsets.length > 0 ? Math.max(...offsets) : 0;
  const isMilliseconds = avgDuration >= 200 || maxOffset >= 2000;

  return items
      .map((item) => {
        const cleanText = item.text.replace(/\s+/g, " ").trim();
        const rawOffset = Number(item.offset);
        if (Number.isFinite(rawOffset) && rawOffset >= 0) {
          const seconds = isMilliseconds ?
            Math.floor(rawOffset / 1000) :
            Math.floor(rawOffset);
          return `[${seconds}s] ${cleanText}`;
        }
        return cleanText;
      })
      .filter(Boolean)
      .join("\n")
      .trim();
}

/**
 * @param {string} videoId YouTube video ID.
 * @return {Promise<{title: string, author: string, description: string, transcript: string}>}
 */
async function fetchYouTubeMetadataAndTranscript(videoId) {
  const [defaultResult, idResult, enResult, htmlResult] =
    await Promise.allSettled([
      YoutubeTranscript.fetchTranscript(videoId),
      YoutubeTranscript.fetchTranscript(videoId, {lang: "id"}),
      YoutubeTranscript.fetchTranscript(videoId, {lang: "en"}),
      fetchYouTubeMetadataHtmlFallback(videoId),
    ]);

  let transcript =
    extractYoutubeTranscriptPackageText(defaultResult) ||
    extractYoutubeTranscriptPackageText(idResult) ||
    extractYoutubeTranscriptPackageText(enResult);

  if (!transcript) {
    [defaultResult, idResult, enResult].forEach((result, index) => {
      if (result.status === "rejected") {
        logger.warn(
            "youtube-transcript strategy " + (index + 1) + " failed",
            {
              message: result.reason && result.reason.message,
            },
        );
      }
    });
  }

  const htmlData =
    htmlResult.status === "fulfilled" ?
      htmlResult.value :
      {
        title: "",
        author: "",
        description: "",
        transcript: "",
        durationSeconds: null,
      };

  if (!transcript && htmlData.transcript) {
    transcript = htmlData.transcript;
    logger.info(
        "Using HTML captionTrack fallback: " + transcript.length + " chars.",
    );
  }

  let durationSeconds =
    typeof htmlData.durationSeconds === "number" && htmlData.durationSeconds > 0 ?
      htmlData.durationSeconds :
      null;
  if (!durationSeconds && transcript) {
    const matches = transcript.match(/\[(\d+)s\]/g) || [];
    let maxSec = 0;
    for (const m of matches) {
      const sec = Number(m.replace(/[^\d]/g, ""));
      if (Number.isFinite(sec) && sec > maxSec) maxSec = sec;
    }
    if (maxSec > 0) {
      durationSeconds = maxSec + 10;
    }
  }

  logger.info("YouTube metadata result", {
    title: Boolean(htmlData.title),
    descriptionChars: htmlData.description.length,
    transcriptChars: transcript.length,
    durationSeconds,
  });

  return {
    title: htmlData.title || "",
    author: htmlData.author || "",
    description: htmlData.description || "",
    transcript,
    durationSeconds,
  };
}

/**
 * Unwraps login-wall redirect URLs such as Instagram `/accounts/login/?next=...`
 * or Facebook `/login/?next=...` back to the canonical target post URL.
 *
 * @param {string} url Candidate URL.
 * @return {string}
 */
function unwrapLoginRedirectUrl(url) {
  const trimmed = String(url || "").trim();
  if (!trimmed) return "";
  try {
    const parsed = new URL(trimmed);
    const lowerPath = parsed.pathname.toLowerCase();
    const isLoginGate =
      lowerPath.includes("/login") ||
      lowerPath.includes("/accounts/login") ||
      lowerPath.includes("/signin") ||
      lowerPath.includes("/checkpoint");
    if (!isLoginGate) return trimmed;

    for (const key of ["next", "redirect_url", "redirect", "url", "u"]) {
      const target = parsed.searchParams.get(key);
      if (!target) continue;
      const decoded = target.trim();
      if (/^https?:\/\//i.test(decoded)) {
        return decoded;
      }
      if (decoded.startsWith("/")) {
        return `${parsed.origin}${decoded}`;
      }
    }
  } catch (_) {
    // Keep original string if URL parsing fails.
  }
  return trimmed;
}

/**
 * Decodes JSON-escaped strings (e.g. `\u0026`, `\/`, `\n`) and HTML entities.
 *
 * @param {string} raw Raw string.
 * @return {string}
 */
function decodeJsonEscapedString(raw) {
  if (!raw || typeof raw !== "string") return "";
  try {
    const parsed = JSON.parse(`"${raw}"`);
    if (typeof parsed === "string") return decodeHtmlEntities(parsed);
  } catch (_) {
    // Fallback below.
  }
  return decodeHtmlEntities(
      raw
          .replace(/\\"/g, "\"")
          .replace(/\\\//g, "/")
          .replace(/\\\\/g, "\\")
          .replace(/\\n/g, "\n")
          .replace(/\\r/g, "\r")
          .replace(/\\t/g, "\t")
          .replace(/\\u([0-9a-fA-F]{4})/g, (_, hex) =>
            String.fromCharCode(parseInt(hex, 16)),
          ),
  );
}

/**
 * Resolves shortlinks and share redirects (TikTok, Instagram, Facebook, Reddit, X, Pinterest, etc.)
 * and unwraps login-wall `?next=` redirects.
 *
 * @param {string} url Input URL.
 * @return {Promise<string>}
 */
async function resolveSocialRedirectUrl(url) {
  try {
    const res = await safeAxiosGet(url, {
      timeout: 8000,
      maxRedirects: 8,
      validateStatus: (s) => s >= 200 && s < 500,
      headers: {
        "User-Agent": MOBILE_USER_AGENT,
        "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
      },
    });
    const finalUrl =
      res.request &&
      res.request.res &&
      res.request.res.responseUrl;
    if (finalUrl && typeof finalUrl === "string" && finalUrl.startsWith("http")) {
      const unwrapped = unwrapLoginRedirectUrl(finalUrl);
      if (unwrapped && unwrapped !== url) {
        return unwrapped;
      }
    }
    if (typeof res.data === "string" && res.data.trim()) {
      const $ = cheerio.load(res.data);
      const canonical =
        $("meta[property=\"og:url\"]").attr("content") ||
        $("link[rel=\"canonical\"]").attr("href");
      if (canonical && canonical.startsWith("http")) {
        return unwrapLoginRedirectUrl(decodeHtmlEntities(canonical.trim()));
      }
    }
  } catch (_) {
    // Keep original URL on failure.
  }
  return unwrapLoginRedirectUrl(url);
}

/**
 * Returns true when `text` is generic social login-wall boilerplate.
 *
 * @param {string} text Candidate text.
 * @return {boolean}
 */
function isSocialLoginBoilerplate(text) {
  if (!text || typeof text !== "string") return true;
  const lower = text.trim().toLowerCase();
  if (!lower) return true;
  return (
    lower.includes("create an account or log in to instagram") ||
    lower.includes("login • instagram") ||
    lower.includes("sign up to see photos and videos") ||
    lower.includes("log in to instagram") ||
    lower.includes("log in to facebook") ||
    lower.includes("log into facebook") ||
    lower.includes("log in or sign up to view") ||
    lower.includes("see posts, photos and more on facebook") ||
    lower.includes("you must log in to continue") ||
    lower.includes("javascript is not available") ||
    lower.includes("something went wrong, but don’t fret") ||
    lower.includes("something went wrong, but don't fret") ||
    lower === "instagram" ||
    lower === "facebook" ||
    lower === "tiktok" ||
    lower === "tiktok - make your day" ||
    lower === "x" ||
    lower === "twitter"
  );
}

/**
 * Returns true when URL looks like an image file or image thumbnail endpoint.
 *
 * @param {string} url Candidate URL.
 * @return {boolean}
 */
function looksLikeImageUrl(url) {
  const lower = String(url || "").trim().toLowerCase();
  if (!lower) return false;
  if (/\.(jpe?g|png|webp|gif|bmp|avif|heic|svg)(\?|#|$)/i.test(lower)) {
    return true;
  }
  if (
    lower.includes("pbs.twimg.com/") ||
    lower.includes("i.ytimg.com/") ||
    lower.includes("img.youtube.com/") ||
    lower.includes("preview.redd.it/") ||
    lower.includes("i.redd.it/") ||
    lower.includes("i.pinimg.com/")
  ) {
    return true;
  }
  return false;
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isDirectVideoFileUrl(url) {
  const trimmed = String(url || "").trim();
  if (!/^https?:\/\//i.test(trimmed)) return false;
  if (looksLikeImageUrl(trimmed)) return false;
  try {
    const parsed = new URL(trimmed);
    const lowerPath = parsed.pathname.toLowerCase();
    if (/\.(mp4|mov|webm|m4v|3gp|mkv|ogv)(\?|#|$)/i.test(lowerPath)) {
      return true;
    }
    const mimeHint = parsed.searchParams.get("mime_type") ||
      parsed.searchParams.get("mime") ||
      "";
    if (mimeHint.toLowerCase().startsWith("video/")) return true;
  } catch (_) {
    return false;
  }
  return false;
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isDirectAudioFileUrl(url) {
  const trimmed = String(url || "").trim();
  if (!/^https?:\/\//i.test(trimmed)) return false;
  try {
    const parsed = new URL(trimmed);
    return /\.(mp3|m4a|wav|ogg|aac|flac|opus)$/i.test(parsed.pathname);
  } catch (_) {
    return false;
  }
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isDirectImageFileUrl(url) {
  const trimmed = String(url || "").trim();
  if (!/^https?:\/\//i.test(trimmed)) return false;
  try {
    const parsed = new URL(trimmed);
    return /\.(jpe?g|png|webp|heic|gif)$/i.test(parsed.pathname);
  } catch (_) {
    return false;
  }
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isDirectPdfFileUrl(url) {
  const trimmed = String(url || "").trim();
  if (!/^https?:\/\//i.test(trimmed)) return false;
  try {
    const parsed = new URL(trimmed);
    return /\.pdf$/i.test(parsed.pathname);
  } catch (_) {
    return false;
  }
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isDirectMediaUrl(url) {
  return (
    isDirectVideoFileUrl(url) ||
    isDirectAudioFileUrl(url) ||
    isDirectImageFileUrl(url) ||
    isDirectPdfFileUrl(url)
  );
}

/**
 * @param {string} url Any YouTube URL.
 * @return {string}
 */
function extractYouTubeVideoId(url) {
  const trimmed = String(url || "").trim();
  if (!trimmed) return "";
  try {
    const parsed = new URL(trimmed);
    const host = parsed.hostname.toLowerCase();
    if (host === "youtu.be" || host.endsWith(".youtu.be")) {
      const seg = parsed.pathname.split("/").filter(Boolean)[0] || "";
      if (/^[A-Za-z0-9_-]{6,20}$/.test(seg)) return seg;
    }
    if (
      host.includes("youtube.com") ||
      host.includes("youtube-nocookie.com")
    ) {
      const vParam = parsed.searchParams.get("v");
      if (vParam && /^[A-Za-z0-9_-]{6,20}$/.test(vParam)) return vParam;
      const pathMatch = parsed.pathname.match(
          /^\/(?:shorts|embed|v|live)\/([A-Za-z0-9_-]{6,20})/i,
      );
      if (pathMatch && pathMatch[1]) return pathMatch[1];
    }
  } catch (_) {
    // Fallback to regex below for partial strings.
  }
  const match = trimmed.match(
      /(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:[^#\s]*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{6,20})/i,
  );
  return match ? match[1] : "";
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isYouTubeUrl(url) {
  const lower = String(url || "").toLowerCase();
  if (
    !lower.includes("youtube.com") &&
    !lower.includes("youtube-nocookie.com") &&
    !lower.includes("youtu.be")
  ) {
    return false;
  }
  return Boolean(extractYouTubeVideoId(url));
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isVideoSocialUrl(url) {
  const lower = String(url || "").toLowerCase();

  return (
    isYouTubeUrl(url) ||
    isDirectVideoFileUrl(url) ||
    lower.includes("tiktok.com") ||
    lower.includes("douyin.com") ||
    lower.includes("instagram.com") ||
    lower.includes("instagr.am") ||
    lower.includes("facebook.com") ||
    lower.includes("fb.watch") ||
    lower.includes("fb.me") ||
    lower.includes("x.com") ||
    lower.includes("twitter.com") ||
    lower.includes("t.co/") ||
    lower.includes("reddit.com") ||
    lower.includes("redd.it") ||
    lower.includes("v.redd.it") ||
    lower.includes("pinterest.") ||
    lower.includes("pin.it") ||
    lower.includes("threads.net") ||
    lower.includes("threads.com") ||
    lower.includes("vimeo.com") ||
    lower.includes("dailymotion.com") ||
    lower.includes("dai.ly") ||
    lower.includes("bilibili.com") ||
    lower.includes("b23.tv") ||
    lower.includes("xiaohongshu.com") ||
    lower.includes("xhslink.com") ||
    lower.includes("lemon8-app.com") ||
    lower.includes("snackvideo.com") ||
    lower.includes("likee.video") ||
    lower.includes("streamable.com") ||
    lower.includes("loom.com") ||
    lower.includes("twitch.tv") ||
    lower.includes("rumble.com") ||
    lower.includes("kwai.com") ||
    lower.includes("kuaishou.com")
  );
}

/**
 * Returns true only when `url` is a YouTube link or a direct playable media
 * stream (e.g. `.mp4`, `.m3u8`, `.webm`, or known media stream CDNs), rather
 * than a social post HTML webpage URL or image thumbnail.
 *
 * @param {string} url Candidate video URL.
 * @return {boolean}
 */
function isPlayableVideoStreamUrl(url) {
  const trimmed = String(url || "").trim();
  if (!trimmed || !/^https?:\/\//i.test(trimmed)) return false;
  if (looksLikeImageUrl(trimmed)) return false;
  if (isYouTubeUrl(trimmed)) return true;

  const lower = trimmed.toLowerCase();
  if (
    /\.(mp4|m3u8|webm|mov|m4v|mpd|3gp)(\?|#|$)/i.test(lower) ||
    lower.includes("video.twimg.com") ||
    lower.includes("googlevideo.com") ||
    lower.includes("tiktokcdn") ||
    (lower.includes("cdninstagram.com") &&
      (lower.includes(".mp4") || lower.includes("/v/t"))) ||
    (lower.includes("fbcdn.net") &&
      (lower.includes(".mp4") || lower.includes("video"))) ||
    lower.includes("xhscdn.com") ||
    lower.includes("pinimg.com/videos/") ||
    lower.includes("vimeocdn.com") ||
    lower.includes("cdn-cf-east.streamable.com") ||
    (lower.includes("v.redd.it") &&
      (lower.includes("dash_") ||
        lower.includes("cmaf_") ||
        lower.includes("hls"))) ||
    (lower.includes("firebasestorage.googleapis.com") &&
      /\.(mp4|mov|webm|m4v)/i.test(decodeURIComponent(lower)))
  ) {
    return true;
  }
  return false;
}

/**
 * Returns true when `url` can be downloaded as a binary video file and uploaded
 * to Gemini File API (excludes YouTube web URLs and HLS/DASH text manifests).
 *
 * @param {string} url Candidate video URL.
 * @return {boolean}
 */
function isDownloadableVideoFileUrl(url) {
  const trimmed = String(url || "").trim();
  if (!trimmed || !/^https?:\/\//i.test(trimmed)) return false;
  if (isYouTubeUrl(trimmed) || looksLikeImageUrl(trimmed)) return false;
  const lower = trimmed.toLowerCase();
  if (/\.(m3u8|mpd)(\?|#|$)/i.test(lower) || lower.includes("hlsplaylist")) {
    return false;
  }
  return isPlayableVideoStreamUrl(trimmed) || isDirectVideoFileUrl(trimmed);
}

/**
 * Collects an ordered, deduplicated list of verifiable downloadable video stream
 * URLs from a metadata payload, prioritizing compact MP4 streams first.
 *
 * @param {*} value Value to search.
 * @return {Array<string>}
 */
function findDirectVideoUrls(value) {
  const candidates = [];
  const seen = new Set();

  const addCandidate = (raw, allowTrustedKey = false) => {
    if (typeof raw !== "string") return;
    const trimmed = raw.trim();
    if (!/^https?:\/\//i.test(trimmed)) return;
    if (looksLikeImageUrl(trimmed)) return;
    if (isYouTubeUrl(trimmed)) return;
    const lower = trimmed.toLowerCase();
    if (/\.(m3u8|mpd)(\?|#|$)/i.test(lower)) return;

    const isVerified = isDownloadableVideoFileUrl(trimmed);
    const isSocialHtmlPage =
      /https?:\/\/(?:www\.|m\.)?(?:tiktok\.com\/@|instagram\.com\/(?:p|reel|reels|tv)\/|facebook\.com\/(?:reel|watch|share)|x\.com\/[^/]+\/status|twitter\.com\/[^/]+\/status|reddit\.com\/r\/|pinterest\.[^/]+\/pin\/)/i.test(
          trimmed,
      );
    if (isSocialHtmlPage) return;

    if (isVerified || allowTrustedKey) {
      if (!seen.has(trimmed)) {
        seen.add(trimmed);
        candidates.push(trimmed);
      }
    }
  };

  const priorityKeys = [
    "videoUrls",
    "videoUrl",
    "video_url",
    "play",
    "browser_native_sd_url",
    "playable_url",
    "sd_src_no_ratelimit",
    "sd_src",
    "browser_native_hd_url",
    "playable_url_quality_hd",
    "hdplay",
    "hd_src_no_ratelimit",
    "hd_src",
    "playAddr",
    "play_addr",
    "downloadAddr",
    "downloadUrl",
    "download_url",
    "wmplay",
    "fallback_url",
    "contentUrl",
    "video_versions",
    "url",
    "src",
    "media",
  ];

  const trustedMediaKeys = new Set([
    "videoUrls",
    "videoUrl",
    "video_url",
    "play",
    "hdplay",
    "wmplay",
    "browser_native_sd_url",
    "browser_native_hd_url",
    "playable_url",
    "playable_url_quality_hd",
    "sd_src",
    "sd_src_no_ratelimit",
    "hd_src",
    "hd_src_no_ratelimit",
    "playAddr",
    "play_addr",
    "downloadAddr",
    "downloadUrl",
    "download_url",
    "fallback_url",
    "contentUrl",
  ]);

  const skipKeys = new Set([
    "thumbnail",
    "thumbnailUrl",
    "thumbnail_url",
    "cover",
    "origin_cover",
    "avatar",
    "images",
    "carouselImages",
    "metaImages",
    "photos",
    "audioUrl",
    "outboundUrl",
    "sourceUrl",
    "permalink",
  ]);

  const visit = (node, trustedKey = false, depth = 0) => {
    if (!node || depth > 8) return;
    if (typeof node === "string") {
      addCandidate(node, trustedKey);
      return;
    }
    if (Array.isArray(node)) {
      for (const item of node) {
        visit(item, trustedKey, depth + 1);
      }
      return;
    }
    if (typeof node === "object") {
      for (const key of priorityKeys) {
        if (Object.prototype.hasOwnProperty.call(node, key)) {
          visit(node[key], trustedMediaKeys.has(key), depth + 1);
        }
      }
      for (const key of Object.keys(node)) {
        if (skipKeys.has(key) || priorityKeys.includes(key)) continue;
        visit(node[key], false, depth + 1);
      }
    }
  };

  visit(value);
  return candidates;
}

/**
 * @param {*} value Value to search.
 * @return {string}
 */
function findDirectVideoUrl(value) {
  const urls = findDirectVideoUrls(value);
  return urls.length > 0 ? urls[0] : "";
}

/**
 * Builds platform-appropriate Referer/Origin headers so CDN media downloads do
 * not fail with HTTP 403 Forbidden.
 *
 * @param {string} mediaUrl Target video/audio/image URL.
 * @param {string=} sourceUrl Original page URL.
 * @return {Object}
 */
function refererHeadersForUrl(mediaUrl, sourceUrl = "") {
  const lower = `${mediaUrl || ""} ${sourceUrl || ""}`.toLowerCase();
  const headers = {
    "User-Agent": BROWSER_USER_AGENT,
    "Accept": "*/*",
    "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
  };
  if (lower.includes("tiktok")) {
    headers["Referer"] = "https://www.tiktok.com/";
    headers["Origin"] = "https://www.tiktok.com";
  } else if (lower.includes("instagram") || lower.includes("cdninstagram")) {
    headers["Referer"] = "https://www.instagram.com/";
    headers["Origin"] = "https://www.instagram.com";
  } else if (lower.includes("facebook") || lower.includes("fbcdn")) {
    headers["Referer"] = "https://www.facebook.com/";
    headers["Origin"] = "https://www.facebook.com";
  } else if (lower.includes("bilibili") || lower.includes("bilivideo")) {
    headers["Referer"] = "https://www.bilibili.com/";
  } else if (lower.includes("xiaohongshu") || lower.includes("xhscdn")) {
    headers["Referer"] = "https://www.xiaohongshu.com/";
  } else if (lower.includes("vimeo") || lower.includes("vimeocdn")) {
    headers["Referer"] = "https://vimeo.com/";
  } else if (lower.includes("pinterest") || lower.includes("pinimg")) {
    headers["Referer"] = "https://www.pinterest.com/";
  } else if (lower.includes("reddit") || lower.includes("redd.it")) {
    headers["Referer"] = "https://www.reddit.com/";
  }
  return headers;
}

/**
 * Parses TikTok HTML hydration data (`__UNIVERSAL_DATA_FOR_REHYDRATION__` or `SIGI_STATE`)
 * for caption, author, direct video streams, subtitle tracks, and photo carousels.
 *
 * @param {string} html Raw TikTok HTML.
 * @return {Object}
 */
function parseTikTokHtml(html) {
  const out = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    carouselImages: [],
    subtitleUrls: [],
  };
  if (!html || typeof html !== "string") return out;

  const $ = cheerio.load(html);

  const inspectItemStruct = (item) => {
    if (!item || typeof item !== "object") return;
    const desc = String(item.desc || "").trim();
    if (desc && !isSocialLoginBoilerplate(desc) && desc.length > out.caption.length) {
      out.caption = decodeHtmlEntities(desc);
      out.description = out.caption;
      const firstLine = out.caption.split("\n")[0].trim();
      out.title = firstLine.length > 120 ? `${firstLine.substring(0, 120)}...` : firstLine;
    }
    if (item.author && typeof item.author === "object") {
      out.author = out.author || item.author.nickname || item.author.uniqueId || "";
    }
    if (item.video && typeof item.video === "object") {
      const vid = item.video;
      if (vid.playAddr && String(vid.playAddr).startsWith("http")) {
        out.videoUrls.push(String(vid.playAddr).trim());
      }
      if (vid.downloadAddr && String(vid.downloadAddr).startsWith("http")) {
        out.videoUrls.push(String(vid.downloadAddr).trim());
      }
      if (Array.isArray(vid.bitrateInfo)) {
        for (const info of vid.bitrateInfo) {
          const playAddr = info && info.PlayAddr;
          if (playAddr && Array.isArray(playAddr.UrlList)) {
            for (const u of playAddr.UrlList) {
              if (typeof u === "string" && u.startsWith("http")) {
                out.videoUrls.push(u.trim());
              }
            }
          }
        }
      }
      for (const k of ["originCover", "cover", "dynamicCover"]) {
        if (!out.thumbnailUrl && vid[k] && String(vid[k]).startsWith("http")) {
          out.thumbnailUrl = String(vid[k]).trim();
        }
      }
      if (Array.isArray(vid.subtitleInfos)) {
        for (const sub of vid.subtitleInfos) {
          if (sub && sub.Url && String(sub.Url).startsWith("http")) {
            out.subtitleUrls.push({
              url: String(sub.Url).trim(),
              lang: String(sub.LanguageCodeName || "").toLowerCase(),
            });
          }
        }
      }
    }
    if (item.imagePost && Array.isArray(item.imagePost.images)) {
      for (const imgEntry of item.imagePost.images) {
        const urlList = imgEntry && imgEntry.imageURL && imgEntry.imageURL.urlList;
        if (Array.isArray(urlList) && urlList[0] && String(urlList[0]).startsWith("http")) {
          out.carouselImages.push(String(urlList[0]).trim());
        }
      }
    }
  };

  const universalRaw = $("#__UNIVERSAL_DATA_FOR_REHYDRATION__").html();
  if (universalRaw) {
    try {
      const parsed = JSON.parse(universalRaw.trim());
      const scope = parsed && parsed["__DEFAULT_SCOPE__"];
      const detail = scope && scope["webapp.video-detail"];
      const itemStruct = detail && detail.itemInfo && detail.itemInfo.itemStruct;
      inspectItemStruct(itemStruct);
    } catch (_) {
      // Ignore invalid hydration JSON.
    }
  }

  const sigiRaw = $("#SIGI_STATE").html();
  if (sigiRaw && !out.caption) {
    try {
      const parsed = JSON.parse(sigiRaw.trim());
      const itemModule = parsed && parsed.ItemModule;
      if (itemModule && typeof itemModule === "object") {
        const firstItem = Object.values(itemModule)[0];
        inspectItemStruct(firstItem);
      }
    } catch (_) {
      // Ignore invalid SIGI_STATE JSON.
    }
  }

  if (!out.caption) {
    const ogDesc =
      $("meta[property=\"og:description\"]").attr("content") ||
      $("meta[name=\"description\"]").attr("content") ||
      "";
    const decoded = decodeHtmlEntities(ogDesc.trim());
    if (decoded && !isSocialLoginBoilerplate(decoded)) {
      out.caption = decoded;
      out.description = decoded;
    }
  }

  if (!out.thumbnailUrl) {
    const ogImg = $("meta[property=\"og:image\"]").attr("content") || "";
    if (ogImg.startsWith("http")) out.thumbnailUrl = decodeHtmlEntities(ogImg.trim());
  }

  out.videoUrls = dedupeStrings(out.videoUrls);
  out.videoUrl = out.videoUrls[0] || "";
  out.carouselImages = dedupeStrings(out.carouselImages);
  return out;
}

/**
 * Parses Instagram `/p/{shortcode}/embed/captioned/` or OpenGraph HTML,
 * including double-escaped `contextJSON` and carousel slide images.
 *
 * @param {string} html Raw HTML.
 * @return {Object}
 */
function parseInstagramEmbedHtml(html) {
  const out = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    carouselImages: [],
  };
  if (!html || typeof html !== "string") return out;

  let searchableSource = html;
  const contextJsonMatch = html.match(/"contextJSON"\s*:\s*"((?:[^"\\]|\\.)*)"/i);
  if (contextJsonMatch && contextJsonMatch[1]) {
    const unescapedContext = decodeJsonEscapedString(contextJsonMatch[1]);
    searchableSource = `${unescapedContext}\n${html}`;
  }

  const $ = cheerio.load(html);
  const captionUsername =
    $("a.CaptionUsername").first().text().trim() ||
    $("span.UsernameText").first().text().trim();
  if (captionUsername) {
    out.author = decodeHtmlEntities(captionUsername);
  }
  if (!out.author) {
    const ownerUserMatch = searchableSource.match(
        /"owner"\s*:\s*\{[^{}]*"username"\s*:\s*"([^"\\]+)"/i,
    );
    if (ownerUserMatch && ownerUserMatch[1]) {
      out.author = decodeHtmlEntities(ownerUserMatch[1].trim());
    }
  }

  const captionClone = $("div.Caption").first().clone();
  if (captionClone.length > 0) {
    captionClone.find("a.CaptionUsername").remove();
    captionClone.find("div.CaptionComments").remove();
    captionClone.find("br").replaceWith("\n");
    const captionText = decodeHtmlEntities(captionClone.text()).trim();
    if (captionText && !isSocialLoginBoilerplate(captionText)) {
      out.caption = captionText;
      out.description = captionText;
    }
  }

  const videoRegex = /"video_url"\s*:\s*"((?:[^"\\]|\\.)*)"/gi;
  let vidMatch;
  while ((vidMatch = videoRegex.exec(searchableSource)) !== null) {
    const decodedVid = decodeJsonEscapedString(vidMatch[1]);
    if (decodedVid.startsWith("http")) {
      out.videoUrls.push(decodedVid);
    }
  }
  if (out.videoUrls.length > 0) {
    out.videoUrl = out.videoUrls[0];
  }

  if (!out.caption) {
    const capRegexes = [
      /"edge_media_to_caption"\s*:\s*\{\s*"edges"\s*:\s*\[\s*\{\s*"node"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
      /"caption"\s*:\s*\{\s*(?:[^{}]*,)?\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
      /"accessibility_caption"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
    ];
    for (const rx of capRegexes) {
      const m = searchableSource.match(rx);
      if (m && m[1]) {
        const decodedCap = decodeJsonEscapedString(m[1]).trim();
        if (decodedCap && !isSocialLoginBoilerplate(decodedCap)) {
          out.caption = decodedCap;
          out.description = decodedCap;
          break;
        }
      }
    }
  }

  const displayRegex = /"display_url"\s*:\s*"((?:[^"\\]|\\.)*)"/gi;
  let dispMatch;
  while ((dispMatch = displayRegex.exec(searchableSource)) !== null) {
    const img = decodeJsonEscapedString(dispMatch[1]);
    if (img.startsWith("http")) {
      if (!out.thumbnailUrl) out.thumbnailUrl = img;
      out.carouselImages.push(img);
    }
  }
  if (!out.thumbnailUrl) {
    const embImg = $("img.EmbeddedMediaImage").first().attr("src");
    if (embImg && embImg.startsWith("http")) {
      out.thumbnailUrl = decodeHtmlEntities(embImg);
      out.carouselImages.push(out.thumbnailUrl);
    }
  }

  const ogDesc =
    $("meta[property=\"og:description\"]").attr("content") ||
    $("meta[name=\"description\"]").attr("content") ||
    "";
  if (ogDesc) {
    const decodedOg = decodeHtmlEntities(ogDesc.trim());
    if (!isSocialLoginBoilerplate(decodedOg)) {
      const igMetaMatch = decodedOg.match(
          /^(?:[\d.,KkMmBb]+\s+likes?,\s*[\d.,KkMmBb]+\s+comments?\s*-\s*)?([A-Za-z0-9._]+)\s+on\s+[^:]+:\s*["“]?([\s\S]*?)["”]?\s*\.?$/i,
      );
      if (igMetaMatch) {
        if (!out.author && igMetaMatch[1]) out.author = igMetaMatch[1].trim();
        if (!out.caption && igMetaMatch[2] && !isSocialLoginBoilerplate(igMetaMatch[2])) {
          out.caption = igMetaMatch[2].trim();
          out.description = out.caption;
        }
      } else if (!out.caption) {
        out.caption = decodedOg;
        out.description = decodedOg;
      }
    }
  }

  const ogVideo =
    $("meta[property=\"og:video:secure_url\"]").attr("content") ||
    $("meta[property=\"og:video\"]").attr("content") ||
    $("meta[property=\"og:video:url\"]").attr("content") ||
    "";
  if (ogVideo && ogVideo.startsWith("http")) {
    const decodedOgVid = decodeHtmlEntities(ogVideo.trim());
    out.videoUrls.push(decodedOgVid);
    if (!out.videoUrl) out.videoUrl = decodedOgVid;
  }

  if (!out.thumbnailUrl) {
    const ogImg =
      $("meta[property=\"og:image\"]").attr("content") ||
      $("meta[name=\"twitter:image\"]").attr("content") ||
      "";
    if (ogImg && ogImg.startsWith("http")) {
      out.thumbnailUrl = decodeHtmlEntities(ogImg.trim());
      out.carouselImages.push(out.thumbnailUrl);
    }
  }

  out.videoUrls = dedupeStrings(out.videoUrls);
  out.carouselImages = dedupeStrings(out.carouselImages);

  if (out.caption) {
    const firstLine = out.caption.split("\n")[0].trim();
    out.title = firstLine.length > 100 ? `${firstLine.substring(0, 100)}...` : firstLine;
  }

  return out;
}

/**
 * Parses structured X/Twitter post JSON payload,
 * including quoted tweets, long-form articles, videos, and recipe photo cards.
 *
 * @param {Object} data Parsed JSON object.
 * @return {Object}
 */
function parseTwitterApiPayload(data) {
  const out = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    carouselImages: [],
  };
  if (!data || typeof data !== "object") return out;

  const tweet = data.tweet && typeof data.tweet === "object" ? data.tweet : data;

  const extractTweetText = (node) => {
    if (!node || typeof node !== "object") return "";
    let articleText = "";
    if (node.article && typeof node.article === "object") {
      const artTitle = node.article.title || "";
      const blocks =
        node.article.content && Array.isArray(node.article.content.blocks) ?
          node.article.content.blocks
              .map((b) => (b && b.text ? String(b.text).trim() : ""))
              .filter(Boolean)
              .join("\n") :
          node.article.preview_text || "";
      articleText = [artTitle, blocks].filter(Boolean).join("\n\n");
    }

    const noteTweetText =
      node.note_tweet &&
      node.note_tweet.note_tweet_results &&
      node.note_tweet.note_tweet_results.result &&
      node.note_tweet.note_tweet_results.result.text ?
        String(node.note_tweet.note_tweet_results.result.text) :
        "";

    return String(
        articleText ||
        noteTweetText ||
        (node.raw_text && node.raw_text.text) ||
        node.text ||
        node.full_text ||
        "",
    ).trim();
  };

  const mainText = extractTweetText(tweet);
  const quotedNode = tweet.quote || tweet.quoted_tweet || null;
  const quotedText = extractTweetText(quotedNode);
  const combinedText = [
    mainText,
    quotedText ? `QUOTED POST:\n${quotedText}` : "",
  ].filter(Boolean).join("\n\n");

  if (combinedText) {
    out.caption = combinedText;
    out.description = combinedText;
    const firstLine = (mainText || quotedText).split("\n")[0].trim();
    out.title = firstLine.length > 100 ? `${firstLine.substring(0, 100)}...` : firstLine;
  }

  const authorObj = tweet.author || tweet.user;
  if (authorObj && typeof authorObj === "object") {
    out.author = authorObj.name || authorObj.screen_name || "";
  }
  if (!out.author) {
    out.author = tweet.user_name || tweet.user_screen_name || "";
  }

  const pickMp4Variants = (variants) => {
    if (!Array.isArray(variants)) return [];
    const mp4s = [];
    for (const v of variants) {
      if (!v || typeof v !== "object") continue;
      const cType = String(v.content_type || v.type || "").toLowerCase();
      const vUrl = String(v.url || v.src || "").trim();
      if (!vUrl) continue;
      if (cType.includes("mp4") || vUrl.includes(".mp4")) {
        mp4s.push({url: vUrl, bitrate: Number(v.bitrate) || 0});
      }
    }
    mp4s.sort((a, b) => b.bitrate - a.bitrate);
    return mp4s.map((x) => x.url);
  };

  const collectMediaFromNode = (node) => {
    if (!node || typeof node !== "object") return;
    if (node.media && typeof node.media === "object") {
      if (Array.isArray(node.media.videos)) {
        for (const v of node.media.videos) {
          if (v && v.url) out.videoUrls.push(String(v.url).trim());
          if (v && Array.isArray(v.variants)) {
            out.videoUrls.push(...pickMp4Variants(v.variants));
          }
          if (v && v.thumbnail_url && !out.thumbnailUrl) {
            out.thumbnailUrl = String(v.thumbnail_url).trim();
          }
        }
      }
      if (Array.isArray(node.media.photos)) {
        for (const p of node.media.photos) {
          if (p && p.url) {
            const pUrl = String(p.url).trim();
            out.carouselImages.push(pUrl);
            if (!out.thumbnailUrl) out.thumbnailUrl = pUrl;
          }
        }
      }
    }

    if (Array.isArray(node.media_extended)) {
      for (const m of node.media_extended) {
        if (!m || typeof m !== "object") continue;
        if ((m.type === "video" || m.type === "gif") && m.url) {
          out.videoUrls.push(String(m.url).trim());
        }
        if (m.thumbnail_url && !out.thumbnailUrl) {
          out.thumbnailUrl = String(m.thumbnail_url).trim();
        }
        if (m.url && m.type === "image") {
          const imgUrl = String(m.url).trim();
          out.carouselImages.push(imgUrl);
          if (!out.thumbnailUrl) out.thumbnailUrl = imgUrl;
        }
      }
    }

    if (node.video && Array.isArray(node.video.variants)) {
      out.videoUrls.push(...pickMp4Variants(node.video.variants));
      if (!out.thumbnailUrl && node.video.poster) {
        out.thumbnailUrl = String(node.video.poster).trim();
      }
    }

    if (Array.isArray(node.mediaDetails)) {
      for (const md of node.mediaDetails) {
        if (!md || typeof md !== "object") continue;
        if (md.media_url_https) {
          const imgUrl = String(md.media_url_https).trim();
          if (!out.thumbnailUrl) out.thumbnailUrl = imgUrl;
          if (md.type === "photo") out.carouselImages.push(imgUrl);
        }
        if (md.video_info && Array.isArray(md.video_info.variants)) {
          out.videoUrls.push(...pickMp4Variants(md.video_info.variants));
        }
      }
    }
  };

  collectMediaFromNode(tweet);
  collectMediaFromNode(quotedNode);

  out.videoUrls = dedupeStrings(out.videoUrls);
  out.videoUrl = out.videoUrls[0] || "";
  out.carouselImages = dedupeStrings(out.carouselImages);

  return out;
}

/**
 * Parses Facebook HTML (OpenGraph + embedded Relay JSON for Reels/Watch/Videos),
 * filtering out login-wall boilerplate and collecting SD + HD video streams.
 *
 * @param {string} html Raw HTML.
 * @return {Object}
 */
function parseFacebookHtml(html) {
  const out = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
  };
  if (!html || typeof html !== "string") return out;

  const $ = cheerio.load(html);
  const ogVideo =
    $("meta[property=\"og:video:secure_url\"]").attr("content") ||
    $("meta[property=\"og:video\"]").attr("content") ||
    $("meta[property=\"og:video:url\"]").attr("content") ||
    $("meta[name=\"twitter:player:stream\"]").attr("content") ||
    "";
  if (ogVideo && ogVideo.startsWith("http")) {
    out.videoUrls.push(decodeHtmlEntities(ogVideo.trim()));
  }

  // Prefer HD first for playback clarity, while keeping SD candidates for fast Gemini fallback.
  const streamKeys = [
    "browser_native_hd_url",
    "playable_url_quality_hd",
    "browser_native_sd_url",
    "playable_url",
    "progressive_url",
    "hd_src_no_ratelimit",
    "hd_src",
    "sd_src_no_ratelimit",
    "sd_src",
  ];
  for (const key of streamKeys) {
    const match = html.match(new RegExp(`"${key}"\\s*:\\s*"(https?:[^"]+)"`, "i"));
    if (match && match[1]) {
      const candidate = decodeJsonEscapedString(match[1]);
      if (candidate.startsWith("http")) {
        out.videoUrls.push(candidate);
      }
    }
  }
  out.videoUrls = dedupeStrings(out.videoUrls);
  out.videoUrl = out.videoUrls[0] || "";

  let relayText = "";
  for (const regex of [
    /"message"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"/gi,
    /"description"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"/gi,
    /"savable_description"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"/gi,
  ]) {
    let m;
    while ((m = regex.exec(html)) !== null) {
      const decoded = decodeJsonEscapedString(m[1]).trim();
      if (decoded && !isSocialLoginBoilerplate(decoded) && decoded.length > relayText.length) {
        relayText = decoded;
      }
    }
  }

  const ownerMatch = html.match(
      /"owner"\s*:\s*\{[^{}]*"name"\s*:\s*"((?:[^"\\]|\\.)+)"/i,
  );
  if (ownerMatch && ownerMatch[1]) {
    out.author = decodeJsonEscapedString(ownerMatch[1]).trim();
  }

  const ogDesc =
    $("meta[property=\"og:description\"]").attr("content") ||
    $("meta[name=\"description\"]").attr("content") ||
    $("meta[name=\"twitter:description\"]").attr("content") ||
    "";
  const rawOgDesc = ogDesc ? decodeHtmlEntities(ogDesc.trim()) : "";
  const decodedOgDesc = isSocialLoginBoilerplate(rawOgDesc) ? "" : rawOgDesc;

  out.caption =
    relayText.length >= decodedOgDesc.length ?
      relayText || decodedOgDesc :
      decodedOgDesc;
  out.description = out.caption;

  const ogTitle =
    $("meta[property=\"og:title\"]").attr("content") ||
    $("meta[name=\"twitter:title\"]").attr("content") ||
    $("title").text() ||
    "";
  const decodedTitle = ogTitle ? decodeHtmlEntities(ogTitle.trim()) : "";
  const isGenericFbTitle =
    !decodedTitle ||
    isSocialLoginBoilerplate(decodedTitle) ||
    /^(facebook|log in or sign up to view|watch|reel|video)$/i.test(decodedTitle);
  if (!isGenericFbTitle) {
    out.title = decodedTitle;
  } else if (out.caption) {
    const firstLine = out.caption.split("\n")[0].trim();
    out.title = firstLine.length > 100 ? `${firstLine.substring(0, 100)}...` : firstLine;
  }

  const ogImage =
    $("meta[property=\"og:image\"]").attr("content") ||
    $("meta[name=\"twitter:image\"]").attr("content") ||
    "";
  if (ogImage && ogImage.startsWith("http")) {
    out.thumbnailUrl = decodeHtmlEntities(ogImage.trim());
  }

  return out;
}

/**
 * Parses Reddit `.json` listing array (post + comments + crosspost + reddit_video + audio + gallery + outbound link).
 *
 * @param {Array} listing Reddit JSON listing array.
 * @return {Object|null}
 */
function parseRedditListingJson(listing) {
  if (!Array.isArray(listing) || listing.length === 0) return null;
  const postChildren =
    listing[0] && listing[0].data && listing[0].data.children;
  if (!Array.isArray(postChildren) || postChildren.length === 0) return null;
  const postData = postChildren[0] && postChildren[0].data;
  if (!postData || typeof postData !== "object") return null;

  const crosspostParent =
    Array.isArray(postData.crosspost_parent_list) &&
    postData.crosspost_parent_list.length > 0 ?
      postData.crosspost_parent_list[0] :
      null;

  const title = decodeHtmlEntities(
      postData.title || (crosspostParent && crosspostParent.title) || "",
  );
  const author = postData.author || "";
  const selftext = decodeHtmlEntities(
      postData.selftext || (crosspostParent && crosspostParent.selftext) || "",
  );

  const extractRedditVideoInfo = (node) => {
    if (!node || typeof node !== "object") return {videoUrl: "", audioUrls: []};
    const candidates = [
      node.secure_media && node.secure_media.reddit_video,
      node.media && node.media.reddit_video,
      node.preview && node.preview.reddit_video_preview,
    ];
    for (const rv of candidates) {
      if (rv && typeof rv === "object") {
        const videoUrl = rv.fallback_url ?
          decodeHtmlEntities(String(rv.fallback_url).trim()) :
          (rv.scrubber_media_url ?
            decodeHtmlEntities(String(rv.scrubber_media_url).trim()) :
            "");
        if (videoUrl) {
          const audioUrls = [];
          const baseMatch = videoUrl.match(/^(https?:\/\/v\.redd\.it\/[^/?#]+)\//i);
          if (baseMatch && baseMatch[1] && rv.has_audio !== false) {
            audioUrls.push(`${baseMatch[1]}/DASH_AUDIO_128.mp4`);
            audioUrls.push(`${baseMatch[1]}/DASH_AUDIO_64.mp4`);
            audioUrls.push(`${baseMatch[1]}/DASH_audio.mp4`);
          }
          return {videoUrl, audioUrls};
        }
      }
    }
    if (
      node.url_overridden_by_dest &&
      String(node.url_overridden_by_dest).toLowerCase().endsWith(".mp4")
    ) {
      return {
        videoUrl: decodeHtmlEntities(String(node.url_overridden_by_dest).trim()),
        audioUrls: [],
      };
    }
    return {videoUrl: "", audioUrls: []};
  };

  const primaryMedia = extractRedditVideoInfo(postData);
  const mediaInfo = primaryMedia.videoUrl ?
    primaryMedia :
    extractRedditVideoInfo(crosspostParent);

  let outboundUrl = "";
  const destCandidate =
    postData.url_overridden_by_dest ||
    (crosspostParent && crosspostParent.url_overridden_by_dest) ||
    "";
  if (
    destCandidate &&
    /^https?:\/\//i.test(String(destCandidate)) &&
    !String(destCandidate).includes("reddit.com") &&
    !String(destCandidate).includes("redd.it")
  ) {
    outboundUrl = decodeHtmlEntities(String(destCandidate).trim());
  }

  const images = [];
  const collectImages = (node) => {
    if (!node || typeof node !== "object") return;
    if (
      node.gallery_data &&
      Array.isArray(node.gallery_data.items) &&
      node.media_metadata &&
      typeof node.media_metadata === "object"
    ) {
      for (const item of node.gallery_data.items) {
        const meta = item && node.media_metadata[item.media_id];
        if (meta && meta.s && (meta.s.u || meta.s.gif)) {
          images.push(decodeHtmlEntities(String(meta.s.u || meta.s.gif)));
        }
      }
    }
    if (node.media_metadata && typeof node.media_metadata === "object") {
      for (const val of Object.values(node.media_metadata)) {
        if (val && val.s && (val.s.u || val.s.gif)) {
          images.push(decodeHtmlEntities(String(val.s.u || val.s.gif)));
        }
      }
    }
    if (node.preview && Array.isArray(node.preview.images)) {
      for (const img of node.preview.images) {
        if (img && img.source && img.source.url) {
          images.push(decodeHtmlEntities(String(img.source.url)));
        }
      }
    }
    if (node.thumbnail && String(node.thumbnail).startsWith("http")) {
      images.push(decodeHtmlEntities(String(node.thumbnail)));
    }
  };
  collectImages(postData);
  collectImages(crosspostParent);
  const uniqueImages = dedupeStrings(images);

  const comments = [];
  const visitComments = (children, depth = 0) => {
    if (depth > 3 || !Array.isArray(children)) return;
    for (const child of children) {
      const cData = child && child.data;
      if (!cData || typeof cData !== "object") continue;
      const cAuthor = String(cData.author || "");
      const body = decodeHtmlEntities(String(cData.body || "").trim());
      const isAutoMod = cAuthor.toLowerCase() === "automoderator";
      if (!isAutoMod && body && body !== "[deleted]" && body !== "[removed]") {
        if (cAuthor === author) {
          comments.unshift(body);
        } else {
          comments.push(body);
        }
      }
      if (
        cData.replies &&
        cData.replies.data &&
        Array.isArray(cData.replies.data.children)
      ) {
        visitComments(cData.replies.data.children, depth + 1);
      }
    }
  };

  if (listing.length > 1 && listing[1] && listing[1].data) {
    visitComments(listing[1].data.children);
  }

  let evidence = `REDDIT TITLE: ${title}\n`;
  if (author) evidence += `REDDIT AUTHOR: ${author}\n`;
  if (selftext) evidence += `POST BODY:\n${selftext}\n`;
  if (comments.length > 0) {
    evidence += "TOP COMMENTS:\n";
    for (const c of comments.slice(0, 8)) {
      evidence += `- ${c}\n`;
    }
  }

  return {
    title,
    author,
    description: [selftext, ...comments.slice(0, 8)].filter(Boolean).join("\n\n"),
    caption: [title, selftext, ...comments.slice(0, 8)].filter(Boolean).join("\n\n"),
    videoUrl: mediaInfo.videoUrl,
    videoUrls: mediaInfo.videoUrl ? [mediaInfo.videoUrl] : [],
    audioUrls: mediaInfo.audioUrls,
    outboundUrl,
    thumbnailUrl: uniqueImages[0] || "",
    images: uniqueImages,
    carouselImages: uniqueImages,
    evidence,
  };
}

/**
 * Parses Pinterest HTML (`__PWS_DATA__`, JSON-LD `Recipe` / `VideoObject`, OpenGraph)
 * for video streams, rich pin recipe ingredients, infographic images, and outbound links.
 *
 * @param {string} html Raw Pinterest HTML.
 * @return {Object}
 */
function parsePinterestHtml(html) {
  const out = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    carouselImages: [],
    outboundUrl: "",
  };
  if (!html || typeof html !== "string") return out;

  const $ = cheerio.load(html);

  const pwsRaw = $("#__PWS_DATA__").html();
  if (pwsRaw) {
    try {
      const parsed = JSON.parse(pwsRaw.trim());
      const visitPin = (node, depth = 0) => {
        if (!node || typeof node !== "object" || depth > 12) return;
        if (Array.isArray(node)) {
          for (const item of node) visitPin(item, depth + 1);
          return;
        }
        if (node.videos && node.videos.video_list && typeof node.videos.video_list === "object") {
          const vList = node.videos.video_list;
          const orderedKeys = ["V_720P", "V_EXP7", "V_EXP6", "V_EXP5", "V_480P", "V_360P", "V_HLSV4"];
          for (const k of [...orderedKeys, ...Object.keys(vList)]) {
            const vEntry = vList[k];
            if (vEntry && vEntry.url && String(vEntry.url).startsWith("http")) {
              out.videoUrls.push(String(vEntry.url).trim());
            }
          }
        }
        if (node.story_pin_data && Array.isArray(node.story_pin_data.pages)) {
          for (const page of node.story_pin_data.pages) {
            if (!page || typeof page !== "object") continue;
            if (Array.isArray(page.blocks)) {
              for (const block of page.blocks) {
                if (block && block.text) {
                  out.caption = [out.caption, String(block.text).trim()].filter(Boolean).join("\n");
                }
                if (block && block.video && block.video.video_list) {
                  for (const vEntry of Object.values(block.video.video_list)) {
                    if (vEntry && vEntry.url && String(vEntry.url).startsWith("http")) {
                      out.videoUrls.push(String(vEntry.url).trim());
                    }
                  }
                }
              }
            }
          }
        }
        if (!out.outboundUrl && typeof node.link === "string" && /^https?:\/\//i.test(node.link)) {
          if (!node.link.includes("pinterest.")) {
            out.outboundUrl = node.link.trim();
          }
        }
        if (node.images && node.images.orig && node.images.orig.url) {
          const origUrl = String(node.images.orig.url).trim();
          out.carouselImages.push(origUrl);
          if (!out.thumbnailUrl) out.thumbnailUrl = origUrl;
        }
        if (node.rich_metadata && typeof node.rich_metadata === "object") {
          const rm = node.rich_metadata;
          if (!out.title && rm.title) out.title = decodeHtmlEntities(String(rm.title).trim());
          if (rm.description) {
            const desc = decodeHtmlEntities(String(rm.description).trim());
            if (desc.length > out.description.length) out.description = desc;
          }
          if (rm.recipe && Array.isArray(rm.recipe.categorized_ingredients)) {
            const ingLines = [];
            for (const cat of rm.recipe.categorized_ingredients) {
              if (cat && Array.isArray(cat.ingredients)) {
                for (const ing of cat.ingredients) {
                  const line = [ing.amt, ing.name].filter(Boolean).join(" ").trim();
                  if (line) ingLines.push(line);
                }
              }
            }
            if (ingLines.length > 0) {
              out.caption = [out.caption, "Ingredients:\n" + ingLines.join("\n")].filter(Boolean).join("\n\n");
            }
          }
        }
        for (const val of Object.values(node)) {
          if (val && typeof val === "object") visitPin(val, depth + 1);
        }
      };
      visitPin(parsed);
    } catch (_) {
      // Ignore malformed __PWS_DATA__.
    }
  }

  // Fallback MP4 URLs in raw script tags
  const mp4Matches = html.match(/https?:\/\/v\d*\.pinimg\.com\/videos\/[^"'\s\\]+\.mp4[^"'\s\\]*/gi) || [];
  for (const m of mp4Matches) {
    out.videoUrls.push(decodeJsonEscapedString(m));
  }

  const ogTitle = $("meta[property=\"og:title\"]").attr("content") || $("title").text() || "";
  if (!out.title && ogTitle) out.title = decodeHtmlEntities(ogTitle.trim());
  const ogDesc =
    $("meta[property=\"og:description\"]").attr("content") ||
    $("meta[name=\"description\"]").attr("content") ||
    "";
  if (ogDesc) {
    const decoded = decodeHtmlEntities(ogDesc.trim());
    if (decoded.length > out.description.length) out.description = decoded;
  }
  const ogImg = $("meta[property=\"og:image\"]").attr("content") || "";
  if (ogImg.startsWith("http")) {
    const decodedImg = decodeHtmlEntities(ogImg.trim());
    if (!out.thumbnailUrl) out.thumbnailUrl = decodedImg;
    out.carouselImages.push(decodedImg);
  }

  if (out.description && !out.caption.includes(out.description)) {
    out.caption = [out.description, out.caption].filter(Boolean).join("\n\n");
  }

  out.videoUrls = dedupeStrings(out.videoUrls);
  // Prefer downloadable MP4 over HLS m3u8
  const mp4Only = out.videoUrls.filter((u) => !/\.m3u8(\?|#|$)/i.test(u));
  out.videoUrl = mp4Only[0] || out.videoUrls[0] || "";
  out.carouselImages = dedupeStrings(out.carouselImages);
  return out;
}

/**
 * Parses Vimeo player config JSON (`https://player.vimeo.com/video/{id}/config`)
 * for progressive MP4 streams and WebVTT caption tracks.
 *
 * @param {Object} config Parsed Vimeo config JSON.
 * @return {Object}
 */
function parseVimeoConfig(config) {
  const out = {
    title: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    subtitleUrls: [],
  };
  if (!config || typeof config !== "object") return out;

  const video = config.video || {};
  out.title = String(video.title || "").trim();
  if (video.owner && video.owner.name) {
    out.author = String(video.owner.name).trim();
  }
  if (video.thumbs && typeof video.thumbs === "object") {
    out.thumbnailUrl = video.thumbs["1280"] || video.thumbs["960"] || video.thumbs.base || "";
  }

  const req = config.request || {};
  const files = req.files || {};
  if (Array.isArray(files.progressive)) {
    // Prefer 720p/540p/360p MP4 first for compact fast Gemini upload, then higher resolutions.
    const sorted = files.progressive
        .filter((f) => f && f.url && String(f.url).startsWith("http"))
        .slice()
        .sort((a, b) => Math.abs((a.height || 720) - 720) - Math.abs((b.height || 720) - 720));
    for (const f of sorted) {
      out.videoUrls.push(String(f.url).trim());
    }
  }
  if (Array.isArray(req.text_tracks)) {
    for (const track of req.text_tracks) {
      if (track && track.url) {
        const trackUrl = String(track.url).startsWith("http") ?
          String(track.url).trim() :
          `https://player.vimeo.com${track.url}`;
        out.subtitleUrls.push({
          url: trackUrl,
          lang: String(track.lang || "").toLowerCase(),
        });
      }
    }
  }

  out.videoUrls = dedupeStrings(out.videoUrls);
  out.videoUrl = out.videoUrls[0] || "";
  return out;
}

/**
 * Parses Streamable API JSON (`https://api.streamable.com/videos/{code}`).
 *
 * @param {Object} data Streamable JSON response.
 * @return {Object}
 */
function parseStreamablePayload(data) {
  const out = {
    title: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
  };
  if (!data || typeof data !== "object") return out;

  out.title = String(data.title || "").trim();
  if (data.thumbnail_url) {
    const thumb = String(data.thumbnail_url).trim();
    out.thumbnailUrl = thumb.startsWith("//") ? `https:${thumb}` : thumb;
  }

  if (data.files && typeof data.files === "object") {
    for (const key of ["mp4-mobile", "mp4", "original"]) {
      const f = data.files[key];
      if (f && f.url) {
        const u = String(f.url).trim();
        out.videoUrls.push(u.startsWith("//") ? `https:${u}` : u);
      }
    }
  }
  out.videoUrls = dedupeStrings(out.videoUrls);
  out.videoUrl = out.videoUrls[0] || "";
  return out;
}

/**
 * Fetches and converts the best available subtitle track into a timestamped transcript.
 *
 * @param {Array<Object>} subtitleUrls Candidate subtitle tracks.
 * @param {string} sourceUrl Original page URL.
 * @return {Promise<string>}
 */
async function fetchFirstWorkingSubtitleTranscript(subtitleUrls, sourceUrl) {
  if (!Array.isArray(subtitleUrls) || subtitleUrls.length === 0) return "";
  const sorted = subtitleUrls.slice().sort((a, b) => {
    const score = (lang) => {
      if (lang.startsWith("id")) return 0;
      if (lang.startsWith("en")) return 1;
      return 2;
    };
    return score(a.lang || "") - score(b.lang || "");
  });
  for (const sub of sorted.slice(0, 3)) {
    try {
      const res = await axios.get(sub.url, {
        timeout: 8000,
        responseType: "text",
        headers: refererHeadersForUrl(sub.url, sourceUrl),
      });
      if (typeof res.data === "string" && res.data.trim()) {
        const transcript = parseSubtitleTextToTranscript(res.data);
        if (transcript.length >= 20) return transcript;
      }
    } catch (_) {
      // Try next subtitle track.
    }
  }
  return "";
}

/**
 * Merges fields from `incoming` into `target`, preserving richer text and
 * accumulating video URL candidates and carousel images.
 *
 * @param {Object} target Accumulator metadata object.
 * @param {Object|null} incoming Newly parsed metadata object.
 */
function mergeSocialMetadata(target, incoming) {
  if (!incoming || typeof incoming !== "object") return;
  if (incoming.title && !isSocialLoginBoilerplate(incoming.title) && !target.title) {
    target.title = incoming.title;
  }
  if (
    incoming.caption &&
    !isSocialLoginBoilerplate(incoming.caption) &&
    incoming.caption.length > target.caption.length
  ) {
    target.caption = incoming.caption;
  }
  if (
    incoming.description &&
    !isSocialLoginBoilerplate(incoming.description) &&
    incoming.description.length > target.description.length
  ) {
    target.description = incoming.description;
  }
  if (incoming.author && !target.author) {
    target.author = incoming.author;
  }
  if (incoming.thumbnailUrl && !target.thumbnailUrl) {
    target.thumbnailUrl = incoming.thumbnailUrl;
  }
  if (incoming.transcript && incoming.transcript.length > target.transcript.length) {
    target.transcript = incoming.transcript;
  }
  if (incoming.outboundUrl && !target.outboundUrl) {
    target.outboundUrl = incoming.outboundUrl;
  }
  if (incoming.videoUrl) {
    target.videoUrls.push(incoming.videoUrl);
    if (!target.videoUrl) target.videoUrl = incoming.videoUrl;
  }
  if (Array.isArray(incoming.videoUrls)) {
    target.videoUrls.push(...incoming.videoUrls);
  }
  if (Array.isArray(incoming.audioUrls)) {
    target.audioUrls.push(...incoming.audioUrls);
  }
  if (Array.isArray(incoming.carouselImages)) {
    target.carouselImages.push(...incoming.carouselImages);
  }
  if (Array.isArray(incoming.subtitleUrls)) {
    target.subtitleUrls.push(...incoming.subtitleUrls);
  }
  target.videoUrls = dedupeStrings(target.videoUrls);
  target.audioUrls = dedupeStrings(target.audioUrls);
  target.carouselImages = dedupeStrings(target.carouselImages);
  if (!target.videoUrl && target.videoUrls.length > 0) {
    target.videoUrl = target.videoUrls[0];
  }
}

/**
 * Parses an official `publish.twitter.com/oembed` JSON response into recipe metadata.
 *
 * @param {Object} data Official Twitter oEmbed JSON payload.
 * @return {Object}
 */
function parseTwitterOEmbed(data) {
  const out = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    carouselImages: [],
  };
  if (!data || typeof data !== "object") return out;

  const html = typeof data.html === "string" ? data.html : "";
  if (html.trim()) {
    const $ = cheerio.load(html);
    const text = decodeHtmlEntities($("blockquote").text() || $.text() || "")
        .replace(/\s+\n/g, "\n")
        .replace(/[ \t]+/g, " ")
        .trim();
    if (text) {
      out.caption = text;
      out.description = text;
      const firstLine = text.split("\n")[0].trim();
      out.title = firstLine.length > 100 ? `${firstLine.substring(0, 100)}...` : firstLine;
    }
  }
  out.author = data.author_name ? String(data.author_name).trim() : "";
  return out;
}

/**
 * Optionally fetches official Meta Graph oEmbed metadata when META_OEMBED_ACCESS_TOKEN
 * is configured on the Cloud Function environment.
 *
 * @param {string} targetUrl Canonical Instagram or Facebook URL.
 * @param {"instagram"|"facebook"} platform Meta platform name.
 * @return {Promise<Object|null>}
 */
async function fetchMetaOfficialOEmbed(targetUrl, platform) {
  const token = String(process.env.META_OEMBED_ACCESS_TOKEN || "").trim();
  if (!token) return null;

  const endpoint =
    platform === "facebook" ?
      "https://graph.facebook.com/v20.0/oembed_video" :
      "https://graph.facebook.com/v20.0/instagram_oembed";
  try {
    const res = await axios.get(endpoint, {
      params: {
        url: targetUrl,
        access_token: token,
        omitscript: true,
      },
      timeout: 8000,
    });
    const oe = res && res.data;
    if (!oe || typeof oe !== "object") return null;
    const title = oe.title ? decodeHtmlEntities(String(oe.title).trim()) : "";
    return {
      title,
      caption: title,
      description: title,
      author: oe.author_name ? String(oe.author_name).trim() : "",
      thumbnailUrl: oe.thumbnail_url ? String(oe.thumbnail_url).trim() : "",
    };
  } catch (err) {
    logger.warn("Official Meta oEmbed lookup failed", {
      platform,
      message: err && err.message ? err.message : String(err),
    });
    return null;
  }
}

/**
 * Zero-key fallback extractor using ONLY ToS-safe public metadata, honest headers,
 * and official oEmbed endpoints for TikTok, Instagram, Facebook, X/Twitter, Reddit,
 * Pinterest, Vimeo, Dailymotion, Streamable, Threads, Xiaohongshu, and Bilibili.
 *
 * @param {string} url Target social/video URL.
 * @return {Promise<Object|null>}
 */
const OUTBOUND_EXCLUDED_HOSTS = [
  "tiktok.com",
  "instagram.com",
  "instagr.am",
  "facebook.com",
  "fb.watch",
  "fb.me",
  "twitter.com",
  "x.com",
  "t.co",
  "wa.me",
  "t.me",
  "discord.gg",
  "spotify.com",
  "amzn.to",
  "shopee.co.id",
  "tokopedia.com",
  "linktr.ee",
  "beacons.ai",
  "stan.store",
  "koji.to",
];

/**
 * Extracts a likely recipe blog or YouTube URL from a social caption/description
 * while ignoring self-links, link-in-bio aggregators, and store links.
 *
 * @param {string} text Social caption, title, or description.
 * @param {string=} sourceUrl Original social post URL.
 * @return {string|null}
 */
function extractOutboundRecipeUrlFromText(text, sourceUrl = "") {
  const rawMatches = String(text || "").match(/https?:\/\/[^\s<>"')\]}]+/gi) || [];
  if (rawMatches.length === 0) return null;

  let sourceHost = "";
  try {
    sourceHost = new URL(String(sourceUrl || "")).hostname.toLowerCase().replace(/^www\./, "");
  } catch (_) {
    // Ignore malformed sourceUrl values when normalizing source host.
  }

  const candidates = [];
  for (const raw of rawMatches) {
    const cleaned = raw.replace(/[.,;:!?)}\]]+$/g, "");
    let parsed;
    try {
      parsed = new URL(cleaned);
    } catch (_) {
      continue;
    }
    if (!/^https?:$/i.test(parsed.protocol)) continue;
    const host = parsed.hostname.toLowerCase().replace(/^www\./, "");
    if (!host) continue;
    if (sourceHost && (host === sourceHost || host.endsWith(`.${sourceHost}`))) {
      continue;
    }
    if (
      OUTBOUND_EXCLUDED_HOSTS.some(
          (excluded) => host === excluded || host.endsWith(`.${excluded}`),
      )
    ) {
      continue;
    }
    candidates.push({url: parsed.toString(), host, lower: parsed.toString().toLowerCase()});
  }

  if (candidates.length === 0) return null;
  const preferred = candidates.find((c) =>
    /(?:recipe|resep|cook|food|kitchen|bake|meal|youtube\.com|youtu\.be)/i.test(c.lower),
  );
  return (preferred || candidates[0]).url;
}

/**
 * Resolves redirects and fetches zero-key public oEmbed / HTML metadata for a social URL.
 * @param {string} url Candidate social post URL.
 * @return {Promise<Object|null>} Extracted social metadata payload or null.
 */
async function fetchZeroKeySocialMetadata(url) {
  let targetUrl = String(url || "").trim();
  const lowerInitial = targetUrl.toLowerCase();

  if (
    lowerInitial.includes("vm.tiktok.com") ||
    lowerInitial.includes("vt.tiktok.com") ||
    lowerInitial.includes("tiktok.com/t/") ||
    lowerInitial.includes("/share/") ||
    lowerInitial.includes("fb.watch") ||
    lowerInitial.includes("fb.me") ||
    lowerInitial.includes("instagr.am") ||
    lowerInitial.includes("redd.it") ||
    lowerInitial.includes("/s/") ||
    lowerInitial.includes("t.co/") ||
    lowerInitial.includes("pin.it") ||
    lowerInitial.includes("xhslink.com") ||
    lowerInitial.includes("b23.tv") ||
    lowerInitial.includes("dai.ly") ||
    lowerInitial.includes("bit.ly") ||
    lowerInitial.includes("tinyurl.com") ||
    lowerInitial.includes("s.id/") ||
    lowerInitial.includes("rb.gy/")
  ) {
    targetUrl = await resolveSocialRedirectUrl(targetUrl);
  }

  const lower = targetUrl.toLowerCase();
  const result = {
    resolvedUrl: targetUrl,
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
    videoUrls: [],
    audioUrls: [],
    carouselImages: [],
    subtitleUrls: [],
    transcript: "",
    outboundUrl: "",
  };

  if (lower.includes("tiktok.com")) {
    const [oembedSettled, htmlSettled] = await Promise.allSettled([
      axios.get("https://www.tiktok.com/oembed", {
        params: {url: targetUrl},
        timeout: 9000,
      }),
      axios.get(targetUrl, {
        timeout: 10000,
        headers: {
          "User-Agent": HONEST_SCRAPER_USER_AGENT,
          "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
        },
      }),
    ]);

    if (oembedSettled.status === "fulfilled" && oembedSettled.value.data) {
      const oe = oembedSettled.value.data;
      mergeSocialMetadata(result, {
        title: oe.title || "",
        caption: oe.title || "",
        author: oe.author_name || "",
        thumbnailUrl: oe.thumbnail_url || "",
      });
    }

    if (htmlSettled.status === "fulfilled" && typeof htmlSettled.value.data === "string") {
      const parsedTt = parseTikTokHtml(htmlSettled.value.data);
      mergeSocialMetadata(result, parsedTt);
    }

    if (result.subtitleUrls.length > 0 && !result.transcript) {
      result.transcript = await fetchFirstWorkingSubtitleTranscript(
          result.subtitleUrls,
          targetUrl,
      );
    }
  } else if (lower.includes("instagram.com") || lower.includes("instagr.am")) {
    const metaOEmbed = await fetchMetaOfficialOEmbed(targetUrl, "instagram");
    if (metaOEmbed) {
      mergeSocialMetadata(result, metaOEmbed);
    }
    try {
      const directRes = await axios.get(targetUrl, {
        timeout: 9000,
        headers: {
          "User-Agent": HONEST_SCRAPER_USER_AGENT,
          "Accept-Language": "en-US,en;q=0.9,id;q=0.8",
        },
      });
      if (directRes && typeof directRes.data === "string") {
        mergeSocialMetadata(result, parseInstagramEmbedHtml(directRes.data));
      }
    } catch (_) {
      // Login-walled Instagram posts fall back cleanly to guided media upload.
    }
  } else if (lower.includes("x.com") || lower.includes("twitter.com")) {
    const tweetMatch = targetUrl.match(/(?:status|statuses)\/(\d+)/i);
    if (tweetMatch && tweetMatch[1]) {
      try {
        const oembedRes = await axios.get("https://publish.twitter.com/oembed", {
          params: {url: targetUrl, omit_script: 1},
          timeout: 9000,
        });
        if (oembedRes && oembedRes.data && typeof oembedRes.data === "object") {
          mergeSocialMetadata(result, parseTwitterOEmbed(oembedRes.data));
        }
      } catch (err) {
        logger.warn("Twitter oEmbed lookup failed", {
          message: err && err.message ? err.message : String(err),
        });
      }
    }
  } else if (lower.includes("reddit.com") || lower.includes("redd.it")) {
    const cleanUrl = targetUrl.split("?")[0].replace(/\/$/, "");
    const redditCandidates = [
      cleanUrl.endsWith(".json") ? `${cleanUrl}?raw_json=1` : `${cleanUrl}.json?raw_json=1`,
      cleanUrl
          .replace("https://www.reddit.com", "https://old.reddit.com")
          .replace("https://reddit.com", "https://old.reddit.com") + ".json?raw_json=1",
    ];
    for (const jsonUrl of dedupeStrings(redditCandidates)) {
      try {
        const redditRes = await axios.get(jsonUrl, {
          timeout: 11000,
          headers: {
            "User-Agent": HONEST_SCRAPER_USER_AGENT,
            "Accept": "application/json",
          },
        });
        const parsedReddit = parseRedditListingJson(redditRes.data);
        if (parsedReddit) {
          mergeSocialMetadata(result, parsedReddit);
          break;
        }
      } catch (err) {
        logger.warn("Reddit JSON metadata fetch failed", {
          url: jsonUrl,
          message: err.message,
        });
      }
    }
  } else if (
    lower.includes("facebook.com") ||
    lower.includes("fb.watch") ||
    lower.includes("fb.me")
  ) {
    const metaOEmbed = await fetchMetaOfficialOEmbed(targetUrl, "facebook");
    if (metaOEmbed) {
      mergeSocialMetadata(result, metaOEmbed);
    }
    try {
      const fbRes = await axios.get(targetUrl, {
        timeout: 10000,
        maxRedirects: 5,
        headers: {
          "User-Agent": HONEST_SCRAPER_USER_AGENT,
          "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
          "Accept-Language": "en-US,en;q=0.9,id;q=0.8",
        },
      });
      if (fbRes && typeof fbRes.data === "string" && fbRes.data.trim()) {
        mergeSocialMetadata(result, parseFacebookHtml(fbRes.data));
      }
    } catch (_) {
      // Login-walled Facebook posts fall back cleanly to guided media upload.
    }
  } else if (lower.includes("pinterest.") || lower.includes("pin.it")) {
    try {
      const pinRes = await axios.get(targetUrl, {
        timeout: 11000,
        maxRedirects: 5,
        headers: {
          "User-Agent": BROWSER_USER_AGENT,
          "Accept-Language": "en-US,en;q=0.9,id;q=0.8",
        },
      });
      if (typeof pinRes.data === "string" && pinRes.data.trim()) {
        mergeSocialMetadata(result, parsePinterestHtml(pinRes.data));
      }
    } catch (err) {
      logger.warn("Pinterest fetch failed", {message: err.message});
    }
  } else if (lower.includes("vimeo.com")) {
    const vimeoMatch = targetUrl.match(/vimeo\.com\/(?:video\/|channels\/[\w-]+\/|manage\/videos\/)?(\d+)/i);
    const vimeoId = vimeoMatch ? vimeoMatch[1] : "";
    const tasks = [
      axios.get("https://vimeo.com/api/oembed.json", {
        params: {url: targetUrl},
        timeout: 9000,
      }),
    ];
    if (vimeoId) {
      tasks.push(
          axios.get(`https://player.vimeo.com/video/${vimeoId}/config`, {
            timeout: 9000,
            headers: {"Referer": "https://vimeo.com/", "User-Agent": BROWSER_USER_AGENT},
          }),
      );
    }
    const settled = await Promise.allSettled(tasks);
    if (settled[0].status === "fulfilled" && settled[0].value.data) {
      const oe = settled[0].value.data;
      mergeSocialMetadata(result, {
        title: oe.title || "",
        description: oe.description || "",
        caption: oe.description || "",
        author: oe.author_name || "",
        thumbnailUrl: oe.thumbnail_url || "",
      });
    }
    if (settled[1] && settled[1].status === "fulfilled" && settled[1].value.data) {
      mergeSocialMetadata(result, parseVimeoConfig(settled[1].value.data));
    }
    if (result.subtitleUrls.length > 0 && !result.transcript) {
      result.transcript = await fetchFirstWorkingSubtitleTranscript(
          result.subtitleUrls,
          targetUrl,
      );
    }
  } else if (lower.includes("dailymotion.com") || lower.includes("dai.ly")) {
    const dmMatch = targetUrl.match(/(?:dailymotion\.com\/video\/|dai\.ly\/)([A-Za-z0-9]+)/i);
    const dmId = dmMatch ? dmMatch[1] : "";
    const tasks = [
      axios.get("https://www.dailymotion.com/services/oembed", {
        params: {url: targetUrl, format: "json"},
        timeout: 9000,
      }),
    ];
    if (dmId) {
      tasks.push(
          axios.get(`https://www.dailymotion.com/player/metadata/video/${dmId}`, {
            timeout: 9000,
            headers: {"User-Agent": BROWSER_USER_AGENT},
          }),
      );
    }
    const settled = await Promise.allSettled(tasks);
    if (settled[0].status === "fulfilled" && settled[0].value.data) {
      const oe = settled[0].value.data;
      mergeSocialMetadata(result, {
        title: oe.title || "",
        author: oe.author_name || "",
        thumbnailUrl: oe.thumbnail_url || "",
      });
    }
    if (settled[1] && settled[1].status === "fulfilled" && settled[1].value.data) {
      const meta = settled[1].value.data;
      const subUrls = [];
      if (meta.subtitles && meta.subtitles.data && typeof meta.subtitles.data === "object") {
        for (const [langKey, entry] of Object.entries(meta.subtitles.data)) {
          if (entry && Array.isArray(entry.urls) && entry.urls[0]) {
            subUrls.push({url: String(entry.urls[0]), lang: langKey});
          }
        }
      }
      mergeSocialMetadata(result, {
        title: meta.title || "",
        description: meta.description || "",
        caption: meta.description || "",
        author: meta.owner ? (meta.owner.screenname || meta.owner.username || "") : "",
        thumbnailUrl: meta.poster_url || "",
        subtitleUrls: subUrls,
      });
    }
    if (result.subtitleUrls.length > 0 && !result.transcript) {
      result.transcript = await fetchFirstWorkingSubtitleTranscript(
          result.subtitleUrls,
          targetUrl,
      );
    }
  } else if (lower.includes("streamable.com")) {
    const stMatch = targetUrl.match(/streamable\.com\/(?:e\/|o\/)?([A-Za-z0-9]+)/i);
    if (stMatch && stMatch[1]) {
      try {
        const stRes = await axios.get(`https://api.streamable.com/videos/${stMatch[1]}`, {
          timeout: 9000,
        });
        mergeSocialMetadata(result, parseStreamablePayload(stRes.data));
      } catch (err) {
        logger.warn("Streamable API fetch failed", {message: err.message});
      }
    }
  }

  if (!result.outboundUrl) {
    const captionUrl = extractOutboundRecipeUrlFromText(
        [result.caption, result.description, result.title].filter(Boolean).join("\n"),
        targetUrl,
    );
    if (captionUrl) {
      result.outboundUrl = captionUrl;
    }
  }

  const hasAny =
    result.title ||
    result.description ||
    result.caption ||
    result.author ||
    result.thumbnailUrl ||
    result.videoUrl ||
    result.videoUrls.length > 0 ||
    result.carouselImages.length > 0 ||
    result.transcript ||
    result.outboundUrl;

  return hasAny ? result : null;
}

/**
 * Delegates social/video metadata lookup to ToS-safe extractors (no unofficial
 * downloaders, credential bypasses, or spoofed crawler headers).
 *
 * @param {string} url Target social/video URL.
 * @return {Promise<Object|null>}
 */
async function fetchProxyMetadata(url) {
  return fetchZeroKeySocialMetadata(url);
}

/**
 * Infers MIME type for Gemini File API upload from response Content-Type and URL.
 *
 * @param {string} contentType HTTP Content-Type header.
 * @param {string} url Media URL.
 * @param {string=} fallbackMime Fallback MIME type.
 * @return {string}
 */
function resolveMediaMimeType(contentType, url, fallbackMime = "video/mp4") {
  const ct = String(contentType || "").split(";")[0].trim().toLowerCase();
  if (
    ct.startsWith("video/") ||
    ct.startsWith("audio/") ||
    ct === "application/pdf"
  ) {
    return ct;
  }
  const lowerUrl = String(url || "").toLowerCase();
  if (/\.webm(\?|#|$)/i.test(lowerUrl)) return "video/webm";
  if (/\.mov(\?|#|$)/i.test(lowerUrl)) return "video/quicktime";
  if (/\.m4v(\?|#|$)/i.test(lowerUrl)) return "video/x-m4v";
  if (/\.3gp(\?|#|$)/i.test(lowerUrl)) return "video/3gpp";
  if (/\.mp3(\?|#|$)/i.test(lowerUrl)) return "audio/mpeg";
  if (/\.m4a(\?|#|$)/i.test(lowerUrl)) return "audio/mp4";
  if (/\.wav(\?|#|$)/i.test(lowerUrl)) return "audio/wav";
  if (/\.ogg(\?|#|$)/i.test(lowerUrl)) return "audio/ogg";
  if (/\.pdf(\?|#|$)/i.test(lowerUrl)) return "application/pdf";
  return fallbackMime;
}

/**
 * Downloads a binary media stream (video, audio, or PDF) with strict Content-Type
 * and size validation, uploads to Gemini File API, and waits until ACTIVE.
 *
 * @param {string} mediaUrl Direct media URL.
 * @param {string} sourceUrl Original source URL (for Referer headers).
 * @param {GoogleAIFileManager} fileManager Gemini file manager.
 * @param {string=} fallbackMime Fallback MIME type.
 * @return {Promise<Object>}
 */
async function uploadMediaForGemini(
    mediaUrl,
    sourceUrl,
    fileManager,
    fallbackMime = "video/mp4",
) {
  const controller = new AbortController();
  const tempPath = path.join(
      os.tmpdir(),
      `slera_media_${Date.now()}_${Math.random().toString(36).slice(2, 8)}.bin`,
  );

  try {
    const response = await safeAxiosGet(mediaUrl, {
      responseType: "stream",
      timeout: 120000,
      maxRedirects: 6,
      signal: controller.signal,
      validateStatus: (s) => s >= 200 && s < 300,
      headers: refererHeadersForUrl(mediaUrl, sourceUrl),
    });

    const contentType = String(response.headers["content-type"] || "").toLowerCase();
    if (
      contentType.includes("text/html") ||
      contentType.includes("application/json") ||
      contentType.includes("text/plain") ||
      contentType.includes("mpegurl") ||
      contentType.includes("dash+xml") ||
      contentType.startsWith("image/")
    ) {
      controller.abort();
      throw new Error(`Rejected non-media Content-Type: ${contentType}`);
    }

    const declaredLen = parseInt(response.headers["content-length"] || "0", 10);
    if (declaredLen > MAX_MEDIA_UPLOAD_BYTES) {
      controller.abort();
      throw new Error(`Media exceeds max upload size (${declaredLen} bytes).`);
    }

    let downloadedBytes = 0;
    const writer = fs.createWriteStream(tempPath);

    await new Promise((resolve, reject) => {
      let settled = false;
      const fail = (err) => {
        if (settled) return;
        settled = true;
        controller.abort();
        writer.destroy();
        reject(err);
      };

      response.data.on("data", (chunk) => {
        downloadedBytes += chunk.length;
        if (downloadedBytes > MAX_MEDIA_UPLOAD_BYTES) {
          fail(new Error("Media stream exceeded max upload byte cap."));
        }
      });
      response.data.on("error", fail);
      writer.on("error", fail);
      writer.on("finish", () => {
        if (!settled) {
          settled = true;
          resolve();
        }
      });
      response.data.pipe(writer);
    });

    if (downloadedBytes < 1024) {
      throw new Error(`Downloaded media too small (${downloadedBytes} bytes).`);
    }

    const mimeType = resolveMediaMimeType(contentType, mediaUrl, fallbackMime);
    const uploadedFile = await fileManager.uploadFile(tempPath, {
      mimeType,
      displayName: "recipe_media",
    });

    let file = await fileManager.getFile(uploadedFile.file.name);
    const deadline = Date.now() + MAX_FILE_POLL_MS;
    let pollDelayMs = 2000;

    while (file.state === "PROCESSING") {
      if (Date.now() >= deadline) {
        throw new Error("Gemini media file processing timed out.");
      }
      await new Promise((resolve) => setTimeout(resolve, pollDelayMs));
      pollDelayMs = Math.min(pollDelayMs + 1000, 5000);
      file = await fileManager.getFile(uploadedFile.file.name);
    }

    if (file.state === "FAILED") {
      throw new Error("Gemini media file processing failed.");
    }

    return uploadedFile;
  } finally {
    try {
      if (fs.existsSync(tempPath)) {
        fs.unlinkSync(tempPath);
      }
    } catch (cleanupErr) {
      logger.warn("Temp media cleanup failed", {message: cleanupErr.message});
    }
  }
}

/**
 * Tries each downloadable video candidate URL in order until one uploads cleanly.
 *
 * @param {Array<string>} candidateUrls Ordered video URL candidates.
 * @param {string} sourceUrl Original source page URL.
 * @param {GoogleAIFileManager} fileManager Gemini file manager.
 * @return {Promise<Object>}
 */
async function uploadFirstWorkingVideo(candidateUrls, sourceUrl, fileManager) {
  const filtered = dedupeStrings(candidateUrls)
      .filter((u) => isDownloadableVideoFileUrl(u) || isDirectVideoFileUrl(u))
      .slice(0, 4);

  for (const candidateUrl of filtered) {
    try {
      logger.info("Attempting video download & Gemini File API upload.");
      const uploadedFile = await uploadMediaForGemini(
          candidateUrl,
          sourceUrl,
          fileManager,
          "video/mp4",
      );
      return {uploadedFile, directVideoUrl: candidateUrl};
    } catch (err) {
      logger.warn("Video candidate upload failed; trying next candidate", {
        message: err.message,
      });
    }
  }
  return {uploadedFile: null, directVideoUrl: ""};
}

/**
 * Downloads up to `maxImages` recipe/carousel images as Gemini inlineData parts.
 *
 * @param {Array<string>} imageUrls Candidate image URLs.
 * @param {string} sourceUrl Original source URL.
 * @param {number=} maxImages Max number of inline images.
 * @return {Promise<Array<Object>>}
 */
async function fetchInlineImagesForGemini(
    imageUrls,
    sourceUrl,
    maxImages = MAX_INLINE_IMAGES,
) {
  const uniqueUrls = dedupeStrings(imageUrls).slice(0, maxImages);
  if (uniqueUrls.length === 0) return [];

  const settled = await Promise.allSettled(
      uniqueUrls.map(async (imgUrl) => {
        const res = await safeAxiosGet(imgUrl, {
          responseType: "arraybuffer",
          timeout: 12000,
          maxRedirects: 4,
          maxContentLength: MAX_INLINE_IMAGE_BYTES,
          maxBodyLength: MAX_INLINE_IMAGE_BYTES,
          validateStatus: (s) => s >= 200 && s < 300,
          headers: refererHeadersForUrl(imgUrl, sourceUrl),
        });
        const ct = String(res.headers["content-type"] || "")
            .split(";")[0]
            .trim()
            .toLowerCase();
        const mimeType = ct.startsWith("image/") ? ct : "image/jpeg";
        if (mimeType === "image/svg+xml") return null;
        const buf = Buffer.from(res.data);
        if (buf.length < 512 || buf.length > MAX_INLINE_IMAGE_BYTES) return null;
        return {
          inlineData: {
            mimeType,
            data: buf.toString("base64"),
          },
        };
      }),
  );

  return settled
      .filter((r) => r.status === "fulfilled" && r.value)
      .map((r) => r.value);
}

/**
 * @param {string} evidence Evidence text.
 * @return {boolean}
 */
function hasRecipeKeywords(evidence) {
  const pattern =
    /ingredient|ingredients|bahan|cara\s+membuat|langkah|method|instruction|instructions|step|steps|resep|recipe|masak|memasak|goreng|rebus|panggang|kukus|tumis|aduk|campur|campurkan|masukkan|masukan|tuang|iris|potong|haluskan|marinasi|balur|slerain|mix|stir|bake|fry|boil|saute|sauté|steam|roast|cup|cups|tbsp|tsp|tablespoon|teaspoon|gram|grams|ml\b|liter|litre|oz\b|lb\b|sdm|sdt|gr\b|kg\b|siung|lembar|butir|ruas|sendok|mangkuk|wadah|panci|wajan|°[cf]|derajat|\d+\s*(menit|jam|minutes?|hours?|detik|seconds?)/i;

  return pattern.test(evidence);
}

/**
 * Stricter check than `hasRecipeKeywords`: returns true ONLY when text evidence
 * clearly contains BOTH ingredient measurements/list AND step/cooking instructions,
 * preventing video sources with teaser captions (e.g. "Easy fried rice recipe!")
 * from skipping video download & multimodal visual inspection.
 *
 * @param {string} evidence Collected text evidence.
 * @return {boolean}
 */
function hasCompleteTextRecipeEvidence(evidence) {
  const text = String(evidence || "")
      .replace(/^(?:SOURCE URL|THUMBNAIL|PROXY AUTHOR|AUTHOR|PAGE TITLE|TITLE|META\/OG IMAGES):.*$/gm, "")
      .trim();
  if (text.length < 180) return false;

  const measurementMatches = text.match(
      /\b\d+(?:[.,/]\d+)?\s*(?:g|gr|gram|grams|kg|ml|l|liter|litre|oz|lb|lbs|tbsp|tsp|tablespoons?|teaspoons?|cups?|cloves?|sdm|sdt|siung|buah|butir|bungkus|bks|lembar|lbr|batang|btg|ruas|ikat|potong|slice|slices|can|cans|pcs)\b/gi,
  ) || [];
  const hasIngredientHeading = /\b(ingredients?|bahan(?:-bahan)?|komposisi)\b/i.test(text);
  const hasStepHeading =
    /\b(instructions?|directions?|method|preparation|steps?|cara\s+membuat|cara\s+masak|langkah(?:-langkah)?|how\s+to\s+make)\b/i.test(
        text,
    );
  const cookingVerbs = text.match(
      /\b(fry|bake|boil|simmer|saute|sauté|whisk|chop|slice|mince|preheat|marinate|blend|stir|roast|grill|steam|mix|combine|cook|heat|pour|serve|goreng|rebus|tumis|campur|campurkan|masak|panggang|kukus|aduk|haluskan|potong|iris|marinasi|masukkan|tuang|sajikan|diamkan)\b/gi,
  ) || [];

  const hasStrongIngredients =
    measurementMatches.length >= 3 ||
    (hasIngredientHeading && measurementMatches.length >= 1);
  const hasStrongSteps =
    (hasStepHeading && cookingVerbs.length >= 1) ||
    cookingVerbs.length >= 3;

  return hasStrongIngredients && hasStrongSteps;
}

/**
 * @param {Object} proxyData Proxy metadata object.
 * @return {string}
 */
function proxyDataToEvidence(proxyData) {
  if (!proxyData) return "";

  const parts = [];

  const pushField = (label, value) => {
    if (value && typeof value === "string" && !isSocialLoginBoilerplate(value)) {
      parts.push(`${label}: ${value}`);
    }
  };

  pushField("PROXY TITLE", proxyData.title);
  pushField("PROXY DESCRIPTION", proxyData.description);
  if (proxyData.caption && proxyData.caption !== proxyData.description) {
    pushField("PROXY CAPTION", proxyData.caption);
  }
  pushField("VIDEO TRANSCRIPT", proxyData.transcript);
  pushField("PROXY AUTHOR", proxyData.author);
  pushField("PROXY AUTHOR", proxyData.author_name);
  pushField("THUMBNAIL", proxyData.thumbnailUrl);
  pushField("THUMBNAIL", proxyData.thumbnail_url);

  return parts.join("\n");
}

/**
 * Finds Schema.org Recipe data from JSON-LD items or graph.
 * @param {Array<*>} jsonLdData Parsed JSON-LD objects.
 * @return {Object|null}
 */
/**
 * Returns true if a JSON-LD @type value represents a Schema.org Recipe.
 * @param {*} typeValue Raw @type value.
 * @return {boolean}
 */
function isSchemaRecipeType(typeValue) {
  if (typeof typeValue === "string") {
    const normalized = typeValue.trim().toLowerCase();
    return (
      normalized === "recipe" ||
      normalized === "http://schema.org/recipe" ||
      normalized === "https://schema.org/recipe"
    );
  }
  if (Array.isArray(typeValue)) {
    return typeValue.some(isSchemaRecipeType);
  }
  return false;
}

/**
 * Finds Schema.org Recipe data from JSON-LD items, nested arrays, or @graph.
 * @param {Array<*>} jsonLdData Parsed JSON-LD objects.
 * @return {Object|null}
 */
function findRecipeJsonLd(jsonLdData) {
  if (!Array.isArray(jsonLdData)) return null;
  const visit = (node, depth = 0) => {
    if (!node || depth > 12) return null;
    if (Array.isArray(node)) {
      for (const item of node) {
        const found = visit(item, depth + 1);
        if (found) return found;
      }
      return null;
    }
    if (typeof node === "object") {
      if (isSchemaRecipeType(node["@type"])) {
        return node;
      }
      if (Array.isArray(node["@graph"])) {
        const foundInGraph = visit(node["@graph"], depth + 1);
        if (foundInGraph) return foundInGraph;
      }
    }
    return null;
  };
  return visit(jsonLdData);
}

/**
 * Finds Schema.org VideoObject data from JSON-LD items or graph.
 * @param {Array<*>} jsonLdData Parsed JSON-LD objects.
 * @return {Object|null}
 */
function findVideoObjectJsonLd(jsonLdData) {
  if (!Array.isArray(jsonLdData)) return null;
  const visit = (node, depth = 0) => {
    if (!node || depth > 8) return null;
    if (Array.isArray(node)) {
      for (const item of node) {
        const found = visit(item, depth + 1);
        if (found) return found;
      }
      return null;
    }
    if (typeof node === "object") {
      const t = node["@type"];
      const isVideo =
        (typeof t === "string" && t.toLowerCase().includes("videoobject")) ||
        (Array.isArray(t) && t.some((x) => String(x).toLowerCase().includes("videoobject")));
      if (isVideo) return node;
      for (const val of Object.values(node)) {
        const found = visit(val, depth + 1);
        if (found) return found;
      }
    }
    return null;
  };
  return visit(jsonLdData);
}

/**
 * @param {string} text Text.
 * @return {string}
 */
function slugifyIngredient(text) {
  return String(text || "")
      .toLowerCase()
      .replace(/[^a-z0-9\s]/g, "")
      .trim()
      .replace(/\s+/g, "_");
}

/**
 * Normalizes unicode fraction characters into ASCII fractions.
 *
 * @param {string} text Raw text.
 * @return {string}
 */
function normalizeUnicodeFractions(text) {
  return String(text || "")
      .replace(/½/g, " 1/2 ")
      .replace(/¼/g, " 1/4 ")
      .replace(/¾/g, " 3/4 ")
      .replace(/⅓/g, " 1/3 ")
      .replace(/⅔/g, " 2/3 ")
      .replace(/⅛/g, " 1/8 ")
      .replace(/\s+/g, " ")
      .trim();
}

/**
 * Parses numeric quantity strings including decimals, fractions (`1/2`),
 * and mixed fractions (`1 1/2`).
 *
 * @param {string} qtyStr Raw quantity token.
 * @return {number}
 */
function parseQuantityString(qtyStr) {
  const cleaned = normalizeUnicodeFractions(qtyStr);
  if (!cleaned) return 0.0;

  const mixed = cleaned.match(/^(\d+)\s+(\d+)\s*\/\s*(\d+)$/);
  if (mixed) {
    const whole = parseFloat(mixed[1]);
    const num = parseFloat(mixed[2]);
    const denom = parseFloat(mixed[3]);
    if (denom > 0) return whole + num / denom;
  }

  if (cleaned.includes("/")) {
    const parts = cleaned.split("/");
    const num = parseFloat(parts[0].trim());
    const denom = parseFloat(parts[1].trim());
    if (!isNaN(num) && !isNaN(denom) && denom > 0) {
      return num / denom;
    }
  }

  const parsed = parseFloat(cleaned.replace(",", "."));
  return isNaN(parsed) ? 1.0 : parsed;
}

/**
 * Strips leading dual-unit measurement prefixes (such as `"/ 1 lb ground beef"`,
 * `"/ 1/2 cup flour"`, or `"/ ½ lb chicken"`) from an ingredient name.
 *
 * @param {string} rawName Ingredient name.
 * @return {string}
 */
function stripDualUnitPrefix(rawName) {
  const original = String(rawName || "").trim();
  if (!original) return "";
  const qtyPattern =
    "(?:\\d+(?:\\s+\\d+\\s*\\/\\s*\\d+|\\s*[.,\\/]\\s*\\d+)?|[½¼¾⅓⅔⅛])" +
    "(?:\\s*-\\s*(?:\\d+(?:\\s*[.,\\/]\\s*\\d+)?|[½¼¾⅓⅔⅛]))?";
  const unitPattern =
    "(?:lbs|lb|pounds?|oz|ounces?|cups?|grams?|gr|g|kilograms?|kg|ml|" +
    "liters?|litres?|l|tablespoons?|tbsp|teaspoons?|tsp|sdm|sdt|ons|" +
    "pieces?|pcs|cans?|cloves?|bunches|bunch)\\b";
  const dualUnitRegex = new RegExp(
      `^\\/\\s*${qtyPattern}\\s*${unitPattern}\\.?\\s*(?:of\\s+)?`,
      "i",
  );
  let cleaned = original.replace(dualUnitRegex, "").replace(/\s+/g, " ").trim();
  let next = cleaned.replace(dualUnitRegex, "").replace(/\s+/g, " ").trim();
  while (next !== cleaned && next) {
    cleaned = next;
    next = cleaned.replace(dualUnitRegex, "").replace(/\s+/g, " ").trim();
  }
  return cleaned || original;
}

/**
 * @param {string} line Raw ingredient text.
 * @return {{name: string, quantity: number, unit: string, note: string, ingredientId: string}|null}
 */
function parseStructuredIngredientLine(line) {
  const trimmed = normalizeUnicodeFractions(stripHtmlToPlainText(line));
  if (!trimmed) return null;

  const secukupnyaRegex =
    /^(?:secukupnya|sesuai\s+selera|to\s+taste|as\s+needed)\s+(.*)$/i;
  const secMatch = trimmed.match(secukupnyaRegex);
  if (secMatch) {
    const name = secMatch[1].trim() || trimmed;
    return {
      name,
      quantity: 0.0,
      unit: "secukupnya",
      note: "",
      ingredientId: slugifyIngredient(name),
    };
  }

  const measureRegex =
    /^([\d/.,\s-]+)?\s*(?:(sdm|sdt|kg|gram|gr|g|ons|oz|ounce|ounces|lb|lbs|pound|pounds|ml|liter|l|cup|cups|tbsp|tablespoon|tablespoons|tsp|teaspoon|teaspoons|can|cans|clove|cloves|stalk|stalks|pinch|pinches|dash|piece|pieces|pcs|siung|buah|lembar|lbr|batang|btg|bks|bungkus|butir|ekor|ruas|ikat|jumput|potong|iris|sm|st)\b)?\s*(?:(?:dari|of)\s+)?(.*)$/i;
  const match = trimmed.match(measureRegex);
  if (match) {
    const qtyStr = (match[1] || "").trim();
    const unit = (match[2] || "").trim();
    let name = stripDualUnitPrefix(match[3] || "");
    if (!name) name = trimmed;

    const quantity = qtyStr ? parseQuantityString(qtyStr) : 0.0;

    return {
      name,
      quantity,
      unit,
      note: "",
      ingredientId: slugifyIngredient(name),
    };
  }

  return {
    name: trimmed,
    quantity: 1.0,
    unit: "",
    note: "",
    ingredientId: slugifyIngredient(trimmed),
  };
}

/**
 * @param {string} text Text to extract timers from.
 * @return {Array<number>} Timers in seconds.
 */
function extractTimersFromText(text) {
  const timers = [];
  const regex =
    /(\d+)(?:\s*(?:-|sampai|hingga|to)\s*(\d+))?\s*(menit|jam|detik|mins?|minutes?|hours?|hrs?|sec|seconds?)/gi;
  let match;
  while ((match = regex.exec(text)) !== null) {
    const valStr = match[2] || match[1];
    const unit = (match[3] || "").toLowerCase();
    const val = parseInt(valStr, 10);
    if (!isNaN(val) && val > 0) {
      if (unit.startsWith("j") || unit.startsWith("h")) {
        timers.push(val * 3600);
      } else if (unit.startsWith("d") || unit.startsWith("s")) {
        timers.push(val);
      } else {
        timers.push(val * 60);
      }
    }
  }
  return timers;
}

/**
 * Extracts image URLs from Schema.org image fields.
 *
 * @param {*} rawImage Raw Schema.org image field.
 * @return {Array<string>}
 */
function extractSchemaStepImages(rawImage) {
  const images = [];
  if (typeof rawImage === "string" && rawImage.startsWith("http")) {
    images.push(rawImage.trim());
  } else if (Array.isArray(rawImage)) {
    for (const img of rawImage) {
      images.push(...extractSchemaStepImages(img));
    }
  } else if (rawImage && typeof rawImage === "object") {
    const u = rawImage.url || rawImage.contentUrl || rawImage.thumbnailUrl;
    if (typeof u === "string" && u.startsWith("http")) {
      images.push(u.trim());
    }
  }
  return dedupeCanonicalImageUrls(images);
}

/**
 * Parses Schema.org Recipe into Slera recipe schema.
 * @param {Object|null} recipeLd Recipe JSON-LD.
 * @param {string} url Source URL.
 * @param {string=} pageTitle Fallback title.
 * @param {Array<string>=} pageImages Candidate page images.
 * @return {Object|null}
 */
function parseSchemaOrgRecipe(recipeLd, url, pageTitle = "", pageImages = []) {
  if (!recipeLd) return null;

  const title = stripHtmlToPlainText(
      recipeLd.name || recipeLd.headline || pageTitle || "Imported Recipe",
  );
  const description = stripHtmlToPlainText(recipeLd.description || "");

  let author = "";
  if (recipeLd.author) {
    if (typeof recipeLd.author === "string") {
      author = stripHtmlToPlainText(recipeLd.author);
    } else if (recipeLd.author.name) {
      author = stripHtmlToPlainText(recipeLd.author.name);
    } else if (Array.isArray(recipeLd.author) && recipeLd.author[0]) {
      author = stripHtmlToPlainText(
          recipeLd.author[0].name || String(recipeLd.author[0]),
      );
    }
  }

  let mainImageUrl = "";
  const imageUrls = extractSchemaStepImages(recipeLd.image);
  if (imageUrls.length > 0) {
    mainImageUrl = imageUrls[0];
  } else if (Array.isArray(pageImages) && pageImages.length > 0) {
    mainImageUrl = pageImages[0];
    imageUrls.push(pageImages[0]);
  }

  let videoUrl = "";
  if (recipeLd.video && typeof recipeLd.video === "object") {
    const rawVid = recipeLd.video.contentUrl || recipeLd.video.embedUrl || "";
    if (isPlayableVideoStreamUrl(rawVid)) {
      videoUrl = String(rawVid).trim();
    }
  }

  let servings = 1;
  const rawYield = recipeLd.recipeYield;
  if (typeof rawYield === "number") {
    servings = Math.max(1, Math.min(100, Math.round(rawYield)));
  } else if (typeof rawYield === "string") {
    const match = rawYield.match(/\d+/);
    if (match) {
      servings = Math.max(1, Math.min(100, parseInt(match[0], 10)));
    }
  } else if (Array.isArray(rawYield) && rawYield.length > 0) {
    const match = String(rawYield[0]).match(/\d+/);
    if (match) {
      servings = Math.max(1, Math.min(100, parseInt(match[0], 10)));
    }
  }

  const ingredients = [];
  if (Array.isArray(recipeLd.recipeIngredient)) {
    for (const raw of recipeLd.recipeIngredient) {
      const parsed = parseStructuredIngredientLine(raw);
      if (parsed) ingredients.push(parsed);
    }
  }

  const steps = [];
  const pushStep = (rawText, stepImages = []) => {
    const cleanText = stripHtmlToPlainText(rawText);
    if (!cleanText) return;
    steps.push({
      instruction: cleanText,
      timers: extractTimersFromText(cleanText),
      imageUrls: stepImages,
      videoUrls: [],
      videoTimestamp: null,
      videoEndTimestamp: null,
    });
  };

  const visitSteps = (node) => {
    if (!node) return;
    if (typeof node === "string") {
      const lines = node.split(/\r?\n/).map((s) => s.trim()).filter(Boolean);
      for (const line of lines) pushStep(line);
      return;
    }
    if (Array.isArray(node)) {
      for (const item of node) visitSteps(item);
      return;
    }
    if (typeof node === "object") {
      if (Array.isArray(node.itemListElement) && node.itemListElement.length > 0) {
        visitSteps(node.itemListElement);
        return;
      }
      const text = node.text || node.instruction || node.description || node.name || "";
      if (text) {
        pushStep(text, extractSchemaStepImages(node.image));
      }
    }
  };
  visitSteps(recipeLd.recipeInstructions);

  if (ingredients.length === 0 || steps.length === 0) {
    return null;
  }

  let originalLanguage = "en";
  if (recipeLd.inLanguage) {
    originalLanguage = String(recipeLd.inLanguage).split("-")[0].toLowerCase();
  } else if (
    /\b(dan|yang|dengan|secukupnya|menit|rebus|goreng|tumis|ayam|bawang|bumbu)\b/i.test(
        `${title} ${description}`,
    )
  ) {
    originalLanguage = "id";
  }

  const tags = ["Beginner", "Homemade"];
  if (recipeLd.recipeCuisine) {
    const cuisine = Array.isArray(recipeLd.recipeCuisine) ?
      recipeLd.recipeCuisine[0] :
      recipeLd.recipeCuisine;
    if (cuisine) tags.unshift(String(cuisine));
  }
  const nutrition = cleanParsedNutrition(recipeLd.nutrition, {
    fallbackBasis: "per_serving",
    fallbackSource: "manual",
    fallbackConfidence: "high",
  });

  return {
    needsMoreContent: false,
    title,
    sourceAuthor: author,
    description,
    mainImageUrl,
    imageUrls,
    videoUrl: videoUrl || null,
    servings,
    ingredients,
    steps,
    originalLanguage,
    tags,
    sourceUrl: url,
    ...(nutrition ? {nutrition} : {}),
  };
}

/**
 * Extracts clean readable recipe text from Cheerio DOM after stripping scripts,
 * styles, navigation, and boilerplate elements.
 *
 * @param {Function} $ Loaded Cheerio instance.
 * @return {string}
 */
function extractCleanBodyText($) {
  const $clone = cheerio.load($.html());
  $clone("script, style, noscript, svg, template, iframe, nav, footer, aside").remove();

  const recipeSelectors = [
    "[itemtype*=\"schema.org/Recipe\"]",
    ".wprm-recipe-container",
    ".wprm-recipe",
    ".tasty-recipes",
    ".mv-recipe-card",
    ".recipe-card",
    ".recipe-content",
    "article",
    "main",
  ];

  for (const selector of recipeSelectors) {
    const el = $clone(selector).first();
    if (el.length > 0) {
      const txt = el.text().replace(/\s+/g, " ").trim();
      if (txt.length >= 250) {
        return txt.substring(0, 14000);
      }
    }
  }

  return $clone("body").text().replace(/\s+/g, " ").trim().substring(0, 14000);
}

/**
 * Extracts embedded video URLs (YouTube iframes, HTML5 `<video>`, `<source>`,
 * OpenGraph video, and JSON-LD VideoObject) from an arbitrary webpage.
 *
 * @param {Function} $ Loaded Cheerio instance.
 * @param {Array<*>} jsonLdData Parsed JSON-LD objects.
 * @param {string} baseUrl Page URL for resolving relative paths.
 * @return {{embeddedYouTubeUrl: string, directVideoUrls: Array<string>, videoTranscript: string}}
 */
function extractEmbeddedVideosFromPage($, jsonLdData, baseUrl) {
  let embeddedYouTubeUrl = "";
  const directVideoUrls = [];
  let videoTranscript = "";

  const resolveAbs = (raw) => {
    if (!raw || typeof raw !== "string") return "";
    try {
      return new URL(raw.trim(), baseUrl).toString();
    } catch (_) {
      return "";
    }
  };

  $("iframe").each((_, el) => {
    const src = $(el).attr("src") || $(el).attr("data-src") || $(el).attr("data-lazy-src") || "";
    const abs = resolveAbs(src);
    if (!embeddedYouTubeUrl && abs && isYouTubeUrl(abs)) {
      const ytId = extractYouTubeVideoId(abs);
      if (ytId) embeddedYouTubeUrl = `https://www.youtube.com/watch?v=${ytId}`;
    }
  });

  $("video, video source").each((_, el) => {
    const src = $(el).attr("src") || $(el).attr("data-src") || "";
    const abs = resolveAbs(src);
    if (abs && isPlayableVideoStreamUrl(abs)) {
      directVideoUrls.push(abs);
    }
  });

  const ogVideo =
    $("meta[property=\"og:video:secure_url\"]").attr("content") ||
    $("meta[property=\"og:video:url\"]").attr("content") ||
    $("meta[property=\"og:video\"]").attr("content") ||
    "";
  if (ogVideo) {
    const abs = resolveAbs(ogVideo);
    if (abs && isYouTubeUrl(abs) && !embeddedYouTubeUrl) {
      const ytId = extractYouTubeVideoId(abs);
      if (ytId) embeddedYouTubeUrl = `https://www.youtube.com/watch?v=${ytId}`;
    } else if (abs && isPlayableVideoStreamUrl(abs)) {
      directVideoUrls.push(abs);
    }
  }

  const videoObj = findVideoObjectJsonLd(jsonLdData);
  if (videoObj) {
    if (videoObj.transcript && typeof videoObj.transcript === "string") {
      videoTranscript = videoObj.transcript.trim();
    }
    for (const candidate of [videoObj.contentUrl, videoObj.embedUrl]) {
      const abs = resolveAbs(candidate);
      if (!abs) continue;
      if (isYouTubeUrl(abs) && !embeddedYouTubeUrl) {
        const ytId = extractYouTubeVideoId(abs);
        if (ytId) embeddedYouTubeUrl = `https://www.youtube.com/watch?v=${ytId}`;
      } else if (isPlayableVideoStreamUrl(abs)) {
        directVideoUrls.push(abs);
      }
    }
  }

  return {
    embeddedYouTubeUrl,
    directVideoUrls: dedupeStrings(directVideoUrls),
    videoTranscript,
  };
}

/**
 * @param {string} url URL.
 * @param {Object=} options Optional fetch dependencies.
 * @return {Promise<Object>}
 */
async function scrapeStandardPageEvidence(url, options = {}) {
  const httpClient = options.httpClient || axios;
  let targetUrl = url;
  if (
    url.includes("redd.it") ||
    url.includes("/s/") ||
    url.includes("bit.ly") ||
    url.includes("tinyurl.com") ||
    url.includes("s.id/") ||
    (url.includes("reddit.com") && !url.includes("/comments/"))
  ) {
    targetUrl = await resolveSocialRedirectUrl(url);
  }

  let directUrl = targetUrl;

  if (directUrl.includes("reddit.com")) {
    directUrl = directUrl.split("?")[0].replace(/\/$/, "") + ".json?raw_json=1";
  }

  let responseData = null;
  let responseContentType = "";
  try {
    const response = await safeAxiosGet(directUrl, {
      timeout: 15000,
      maxContentLength: 10 * 1024 * 1024,
      headers: {
        "User-Agent": BROWSER_USER_AGENT,
        "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,text/plain;q=0.8,*/*;q=0.5",
        "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
      },
    }, {
      httpClient,
      dnsLookup: options.dnsLookup,
    });
    responseData = response.data;
    responseContentType = String(response.headers["content-type"] || "").toLowerCase();
  } catch (err) {
    logger.warn("Direct standard page fetch failed, trying reader fallback", {
      url: directUrl,
      message: err.message,
    });
  }

  // Handle direct binary/document media returned at arbitrary URLs (no file extension)
  if (
    responseContentType.startsWith("video/") ||
    responseContentType.startsWith("audio/") ||
    responseContentType.startsWith("image/") ||
    responseContentType.includes("application/pdf")
  ) {
    return {
      evidence: "",
      jsonLdData: [],
      pageTitle: "",
      images: responseContentType.startsWith("image/") ? [targetUrl] : [],
      directVideoUrl: responseContentType.startsWith("video/") ? targetUrl : "",
      directVideoUrls: responseContentType.startsWith("video/") ? [targetUrl] : [],
      detectedMediaContentType: responseContentType.split(";")[0].trim(),
      resolvedUrl: targetUrl,
      embeddedYouTubeUrl: "",
      recipeLd: null,
      schemaRecipe: null,
    };
  }

  if (directUrl.includes("reddit.com") && Array.isArray(responseData)) {
    const parsedReddit = parseRedditListingJson(responseData);
    if (parsedReddit) {
      return {
        evidence: parsedReddit.evidence,
        jsonLdData: [],
        pageTitle: parsedReddit.title,
        images: parsedReddit.images || [],
        directVideoUrl: parsedReddit.videoUrl || "",
        directVideoUrls: parsedReddit.videoUrls || [],
        audioUrls: parsedReddit.audioUrls || [],
        outboundUrl: parsedReddit.outboundUrl || "",
        author: parsedReddit.author || "",
        embeddedYouTubeUrl: "",
        recipeLd: null,
        schemaRecipe: null,
      };
    }
  }

  // Plain text / markdown recipes served directly
  if (
    typeof responseData === "string" &&
    responseData.trim() &&
    (responseContentType.startsWith("text/plain") ||
      responseContentType.startsWith("text/markdown"))
  ) {
    return {
      evidence: `PLAIN TEXT CONTENT:\n${responseData.trim().substring(0, 14000)}\n`,
      jsonLdData: [],
      pageTitle: "",
      images: [],
      directVideoUrl: "",
      directVideoUrls: [],
      embeddedYouTubeUrl: "",
      recipeLd: null,
      schemaRecipe: null,
    };
  }

  let evidence = "";

  if (typeof responseData === "string" && responseData.trim()) {
    const $ = cheerio.load(responseData);
    const pageTitle = decodeHtmlEntities($("title").text().trim());
    const bodyText = extractCleanBodyText($);
    const jsonLdData = [];

    $("script[type=\"application/ld+json\"]").each((_, el) => {
      try {
        const text = $(el).html();
        if (text) jsonLdData.push(JSON.parse(text.trim()));
      } catch (_) {
        // Ignore invalid JSON-LD.
      }
    });

    if (pageTitle) {
      evidence += `PAGE TITLE: ${pageTitle}\n`;
    }

    const metaDesc =
      $("meta[property=\"og:description\"]").attr("content") ||
      $("meta[name=\"description\"]").attr("content") ||
      "";
    if (metaDesc && metaDesc.trim()) {
      evidence += `META DESCRIPTION: ${decodeHtmlEntities(metaDesc.trim())}\n`;
    }

    if (bodyText) {
      evidence += `CONTENT EXCERPT:\n${bodyText}\n`;
    }

    if (jsonLdData.length > 0) {
      evidence += `JSON-LD METADATA:\n${JSON.stringify(jsonLdData, null, 2)}\n`;
    }

    const embeddedVideos = extractEmbeddedVideosFromPage($, jsonLdData, targetUrl);
    if (embeddedVideos.videoTranscript) {
      evidence += `VIDEO TRANSCRIPT:\n${embeddedVideos.videoTranscript}\n`;
    }

    let recipeLd = findRecipeJsonLd(jsonLdData);
    if (!recipeLd) {
      const readItemPropText = (el) => {
        const attr = $(el).attr("content") || $(el).attr("value") || "";
        const raw = attr || $(el).text();
        return String(raw || "").replace(/\s+/g, " ").trim();
      };
      const microIngredients = [];
      $("[itemprop=\"recipeIngredient\"], [itemprop=\"ingredients\"]").each((_, el) => {
        const txt = readItemPropText(el);
        if (txt) microIngredients.push(txt);
      });
      const microSteps = [];
      $("[itemprop=\"recipeInstructions\"]").each((_, el) => {
        const txt = readItemPropText(el);
        if (txt) microSteps.push(txt);
      });
      if (microIngredients.length > 0 && microSteps.length > 0) {
        const microName = readItemPropText($("[itemprop=\"name\"]").first()) || pageTitle;
        const microAuthor = readItemPropText($("[itemprop=\"author\"]").first()) || "";
        const microYield = readItemPropText($("[itemprop=\"recipeYield\"]").first()) || "";
        const microImageEl = $("[itemprop=\"image\"]").first();
        const microImage =
          microImageEl.attr("content") ||
          microImageEl.attr("src") ||
          microImageEl.attr("href") ||
          "";
        recipeLd = {
          "@type": "Recipe",
          "name": microName,
          "author": microAuthor,
          "recipeIngredient": microIngredients,
          "recipeInstructions": microSteps,
          ...(microYield ? {recipeYield: microYield} : {}),
          ...(microImage ? {image: microImage} : {}),
        };
      }
    }

    const images = [];
    const imageSelector =
      "meta[property=\"og:image\"], meta[name=\"twitter:image\"]";

    $(imageSelector).each((_, el) => {
      const content = $(el).attr("content");
      if (content && content.startsWith("http")) {
        images.push(content);
      }
    });

    if (images.length > 0) {
      evidence += `META/OG IMAGES:\n${JSON.stringify(dedupeStrings(images))}\n`;
    }

    const schemaRecipe = parseSchemaOrgRecipe(
        recipeLd,
        url,
        pageTitle,
        dedupeStrings(images),
    );

    return {
      resolvedUrl: targetUrl,
      evidence,
      jsonLdData,
      pageTitle,
      images: dedupeStrings(images),
      directVideoUrl: embeddedVideos.directVideoUrls[0] || "",
      directVideoUrls: embeddedVideos.directVideoUrls,
      embeddedYouTubeUrl: embeddedVideos.embeddedYouTubeUrl,
      recipeLd,
      schemaRecipe,
    };
  }

  return {
    resolvedUrl: targetUrl,
    evidence: "",
    jsonLdData: [],
    pageTitle: "",
    images: [],
    directVideoUrl: "",
    directVideoUrls: [],
    embeddedYouTubeUrl: "",
    recipeLd: null,
    schemaRecipe: null,
  };
}

/**
 * Sanitizes a parsed or Schema.org NutritionInformation map.
 * @param {*} raw Raw nutrition object.
 * @param {Object=} defaults Optional fallback basis/source/confidence.
 * @return {Object|null}
 */
function cleanParsedNutrition(raw, defaults = {}) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;

  const parseBoundedNum = (val, max) => {
    if (val === null || val === undefined || val === "") return null;
    let num = typeof val === "number" ? val : Number.NaN;
    if (!Number.isFinite(num) && typeof val === "string") {
      const m = val.trim().match(/-?\d+(?:\.\d+)?/);
      if (m) num = Number(m[0]);
    }
    if (!Number.isFinite(num)) return null;
    return Math.min(Math.max(num, 0), max);
  };

  const firstDefined = (a, b) => (a !== undefined && a !== null ? a : b);

  const calories = parseBoundedNum(raw.calories, 100000);
  const protein = parseBoundedNum(firstDefined(raw.protein, raw.proteinContent), 10000);
  const carbohydrates = parseBoundedNum(
      firstDefined(raw.carbohydrates, raw.carbohydrateContent),
      10000,
  );
  const fat = parseBoundedNum(firstDefined(raw.fat, raw.fatContent), 10000);

  if (
    calories === null &&
    protein === null &&
    carbohydrates === null &&
    fat === null
  ) {
    return null;
  }

  const out = {
    calories: calories === null ? 0 : calories,
    protein: protein === null ? 0 : protein,
    carbohydrates: carbohydrates === null ? 0 : carbohydrates,
    fat: fat === null ? 0 : fat,
  };

  const saturatedFat = parseBoundedNum(
      firstDefined(raw.saturatedFat, raw.saturatedFatContent),
      10000,
  );
  if (saturatedFat !== null) out.saturatedFat = saturatedFat;

  const fiber = parseBoundedNum(firstDefined(raw.fiber, raw.fiberContent), 5000);
  if (fiber !== null) out.fiber = fiber;

  const sugar = parseBoundedNum(firstDefined(raw.sugar, raw.sugarContent), 10000);
  if (sugar !== null) out.sugar = sugar;

  const sodium = parseBoundedNum(firstDefined(raw.sodium, raw.sodiumContent), 100000);
  if (sodium !== null) out.sodium = sodium;

  const novaNum = Number(raw.novaGroup);
  if (Number.isInteger(novaNum) && novaNum >= 1 && novaNum <= 4) {
    out.novaGroup = novaNum;
  }

  const cleanEnum = (val, allowed) => {
    const s = String(val || "").trim().toLowerCase();
    return allowed.includes(s) ? s : null;
  };
  const nutriScore = cleanEnum(raw.nutriScore, ["a", "b", "c", "d", "e"]);
  if (nutriScore) out.nutriScore = nutriScore;
  const ecoScore = cleanEnum(raw.ecoScore, ["a", "b", "c", "d", "e"]);
  if (ecoScore) out.ecoScore = ecoScore;

  if (typeof raw.servingSize === "string" && raw.servingSize.trim()) {
    out.servingSize = raw.servingSize.trim().substring(0, 100);
  }

  const basis = cleanEnum(
      raw.basis || defaults.fallbackBasis,
      ["per_serving", "per_100g", "per_recipe"],
  );
  if (basis) out.basis = basis;

  const source = cleanEnum(
      raw.source || defaults.fallbackSource,
      [
        "tkpi",
        "usda",
        "kalre_catalog",
        "off",
        "bpom_ocr",
        "ai_estimate",
        "manual",
      ],
  );
  if (source) out.source = source;

  const confidence = cleanEnum(
      raw.confidence || defaults.fallbackConfidence,
      ["high", "medium", "low"],
  );
  if (confidence) out.confidence = confidence;

  return out;
}

/**
 * Builds a Firestore `parsed_cache` document payload matching Security Rules bounds.
 *
 * @param {Object} result Successful parsed recipe payload.
 * @param {string} canonicalUrl Canonical URL associated with the cache entry.
 * @return {Object|null}
 */
function buildParsedCachePayload(result, canonicalUrl) {
  const items = extractRecipeItems(result);
  if (items.length === 0) return null;

  const allowedKeys = [
    "title",
    "description",
    "ingredients",
    "steps",
    "servings",
    "sourceType",
    "sourceUrl",
    "sourceAuthor",
    "originalLanguage",
    "tags",
    "imageUrls",
    "videoUrl",
    "videoDurationSeconds",
    "mainImageUrl",
    "thumbnailUrl",
    "notes",
    "portionSize",
    "hardware",
    "originRegion",
    "nutrition",
  ];
  const sanitizeEntry = (entry) => {
    const copy = {};
    for (const key of allowedKeys) {
      if (entry[key] !== undefined && entry[key] !== null) {
        copy[key] = entry[key];
      }
    }
    const cleanNutrition = cleanParsedNutrition(entry.nutrition);
    if (cleanNutrition) {
      copy.nutrition = cleanNutrition;
    } else {
      delete copy.nutrition;
    }
    copy.title = String(entry.title || "Recipe").trim().substring(0, 200);
    copy.description = String(entry.description || "").trim().substring(0, 3000);
    copy.ingredients = Array.isArray(entry.ingredients) ? entry.ingredients.slice(0, 120) : [];
    copy.steps = Array.isArray(entry.steps) ? entry.steps.slice(0, 100) : [];
    copy.imageUrls = dedupeCanonicalImageUrls(
        entry.imageUrls,
        copy.mainImageUrl ? [copy.mainImageUrl] : [],
    );
    const servingsNum = Number(entry.servings);
    copy.servings = Number.isFinite(servingsNum) ?
      Math.max(1, Math.min(100, Math.round(servingsNum))) :
      1;
    if (canonicalUrl && !copy.sourceUrl) {
      copy.sourceUrl = String(canonicalUrl).substring(0, 1500);
    }
    return copy;
  };

  const sanitizedItems = items.slice(0, 20).map(sanitizeEntry);
  const payload = Object.assign({}, sanitizedItems[0]);
  if (sanitizedItems.length > 1) {
    payload.recipes = sanitizedItems;
  }
  if (canonicalUrl) {
    payload.canonicalUrl = String(canonicalUrl).substring(0, 1500);
  }
  if (Timestamp && typeof Timestamp.now === "function") {
    payload.cachedAt = Timestamp.now();
  }
  return payload;
}

/**
 * Looks up `parsed_cache` across an ordered list of candidate SHA-256 document IDs.
 *
 * @param {Array<string>} hashes Candidate SHA-256 hashes.
 * @return {Promise<{hash: string, data: Object}|null>}
 */
async function readParsedCacheByHashes(hashes) {
  if (!db || typeof db.collection !== "function") return null;
  const uniqueHashes = dedupeStrings(hashes).filter((h) => /^[a-f0-9]{64}$/.test(h));
  for (const hash of uniqueHashes) {
    try {
      const doc = await db.collection("parsed_cache").doc(hash).get();
      if (doc && doc.exists) {
        const data = doc.data();
        if (data && hasRecipeResult(data)) {
          return {hash, data};
        }
      }
    } catch (err) {
      logger.warn("Server parsed_cache read failed", {
        hashPrefix: hash.substring(0, 8),
        message: err && err.message ? err.message : String(err),
      });
    }
  }
  return null;
}

/**
 * Normalizes a cached recipe payload (both top-level fields and `recipes[]`
 * entries) by deduplicating `imageUrls` against `mainImageUrl`, stripping
 * dual-unit prefixes from ingredient names with `ingredientId` refresh, and
 * normalizing step clip timestamps against video duration.
 *
 * @param {Object} cachedData Raw cached Firestore document data.
 * @param {Object=} options Optional `{videoDurationSeconds}` override.
 * @return {{normalizedData: Object, changed: boolean}}
 */
function normalizeCachedRecipePayload(cachedData, {videoDurationSeconds = null} = {}) {
  if (!cachedData || typeof cachedData !== "object") {
    return {normalizedData: cachedData, changed: false};
  }

  const overrideDuration =
    typeof videoDurationSeconds === "number" &&
    Number.isFinite(videoDurationSeconds) &&
    videoDurationSeconds > 0 ?
      Math.floor(videoDurationSeconds) :
      null;

  const normalizeEntry = (entry, fallbackDuration = null) => {
    if (!entry || typeof entry !== "object") {
      return {normalizedEntry: entry, entryChanged: false};
    }

    const next = Object.assign({}, entry);
    let entryChanged = false;

    const entryDuration =
      typeof entry.videoDurationSeconds === "number" &&
      Number.isFinite(entry.videoDurationSeconds) &&
      entry.videoDurationSeconds > 0 ?
        Math.floor(entry.videoDurationSeconds) :
        null;
    const effectiveDuration = overrideDuration || fallbackDuration || entryDuration;

    if (effectiveDuration !== null && entry.videoDurationSeconds !== effectiveDuration) {
      next.videoDurationSeconds = effectiveDuration;
      entryChanged = true;
    }

    if (Array.isArray(entry.imageUrls)) {
      const mainImg = typeof entry.mainImageUrl === "string" ? entry.mainImageUrl.trim() : "";
      const dedupedImages = dedupeCanonicalImageUrls(
          entry.imageUrls,
          mainImg ? [mainImg] : [],
      );
      const imagesChanged =
        dedupedImages.length !== entry.imageUrls.length ||
        dedupedImages.some((u, idx) => u !== entry.imageUrls[idx]);
      if (imagesChanged) {
        next.imageUrls = dedupedImages;
        entryChanged = true;
      }
    }

    if (Array.isArray(entry.ingredients)) {
      let ingredientsChanged = false;
      const cleanedIngredients = entry.ingredients.map((ing) => {
        if (!ing || typeof ing !== "object") return ing;
        const origName = typeof ing.name === "string" ? ing.name : "";
        if (!origName) return ing;
        const cleanedName = stripDualUnitPrefix(origName);
        if (cleanedName !== origName) {
          ingredientsChanged = true;
          const nextSlug = slugifyIngredient(cleanedName);
          return Object.assign({}, ing, {
            name: cleanedName,
            ingredientId: nextSlug || ing.ingredientId || "",
          });
        }
        return ing;
      });
      if (ingredientsChanged) {
        next.ingredients = cleanedIngredients;
        entryChanged = true;
      }
    }

    if (Array.isArray(entry.steps)) {
      const normalizedSteps = normalizeStepClips(entry.steps, effectiveDuration);
      const stepsChanged =
        normalizedSteps.length === entry.steps.length &&
        normalizedSteps.some((normStep, idx) => {
          const origStep = entry.steps[idx];
          if (!origStep || typeof origStep !== "object") return false;
          const origStart = origStep.videoTimestamp === undefined ? null : origStep.videoTimestamp;
          const normStart =
            normStep && normStep.videoTimestamp !== undefined ? normStep.videoTimestamp : null;
          const origEnd =
            origStep.videoEndTimestamp === undefined ? null : origStep.videoEndTimestamp;
          const normEnd =
            normStep && normStep.videoEndTimestamp !== undefined ? normStep.videoEndTimestamp : null;
          return origStart !== normStart || origEnd !== normEnd;
        });
      if (stepsChanged) {
        next.steps = normalizedSteps;
        entryChanged = true;
      }
    }

    return {normalizedEntry: next, entryChanged};
  };

  const topResult = normalizeEntry(cachedData, overrideDuration);
  const normalizedData = topResult.normalizedEntry;
  let changed = topResult.entryChanged;

  if (Array.isArray(cachedData.recipes)) {
    const topDuration =
      typeof normalizedData.videoDurationSeconds === "number" &&
      normalizedData.videoDurationSeconds > 0 ?
        normalizedData.videoDurationSeconds :
        overrideDuration;
    let recipesChanged = false;
    const nextRecipes = cachedData.recipes.map((item) => {
      const itemResult = normalizeEntry(item, topDuration);
      if (itemResult.entryChanged) {
        recipesChanged = true;
      }
      return itemResult.normalizedEntry;
    });
    if (recipesChanged) {
      normalizedData.recipes = nextRecipes;
      changed = true;
    }
  }

  return {normalizedData, changed};
}

/**
 * Safely writes back normalized cache fields to `parsed_cache` without ever
 * breaking the caller response if Firestore fails.
 *
 * @param {string} hash `parsed_cache` document ID.
 * @param {Object} normalizedData Normalized cache payload.
 * @param {Function=} customWriter Optional injected writer for unit tests.
 * @return {Promise<void>}
 */
async function persistNormalizedCacheHit(hash, normalizedData, customWriter = null) {
  if (!hash || !normalizedData) return;
  try {
    const payloadToPersist = Object.assign({}, normalizedData, (
      Timestamp && typeof Timestamp.now === "function" ?
        {cachedAt: Timestamp.now()} :
        {}
    ));
    if (typeof customWriter === "function") {
      await customWriter(hash, payloadToPersist);
      return;
    }
    if (db && typeof db.collection === "function") {
      await db.collection("parsed_cache").doc(hash).set(payloadToPersist, {merge: true});
    }
  } catch (err) {
    logger.warn("Failed to refresh normalized parsed_cache doc", {
      hashPrefix: String(hash).substring(0, 8),
      message: err && err.message ? err.message : String(err),
    });
  }
}

/**
 * Normalizes a `parsed_cache` hit (including resolving YouTube duration when
 * missing) and refreshes the Firestore cache document if anything changed.
 *
 * @param {{hash: string, data: Object}} hit Cache hit returned by `readParsedCacheByHashes`.
 * @param {Object=} options Optional `{url, fetchYouTubeMetadata, writeCacheHit}`.
 * @return {Promise<{normalizedData: Object, changed: boolean}>}
 */
async function normalizeAndRefreshCacheHit(hit, options = {}) {
  if (!hit || !hit.data) return {normalizedData: null, changed: false};
  const targetUrl = options.url || hit.data.canonicalUrl || hit.data.sourceUrl || "";
  const fetchYtMeta = options.fetchYouTubeMetadata || fetchYouTubeMetadataHtmlFallback;
  let videoDurationSeconds =
    typeof hit.data.videoDurationSeconds === "number" &&
    Number.isFinite(hit.data.videoDurationSeconds) &&
    hit.data.videoDurationSeconds > 0 ?
      Math.floor(hit.data.videoDurationSeconds) :
      null;

  if (!videoDurationSeconds && targetUrl && isYouTubeUrl(targetUrl)) {
    const ytVidId = extractYouTubeVideoId(targetUrl);
    if (ytVidId) {
      try {
        const ytMeta = await fetchYtMeta(ytVidId);
        if (ytMeta && typeof ytMeta.durationSeconds === "number" && ytMeta.durationSeconds > 0) {
          videoDurationSeconds = Math.floor(ytMeta.durationSeconds);
        }
      } catch (_) {
        // Ignore YouTube metadata lookup failures on cache hits.
      }
    }
  }

  const {normalizedData, changed} = normalizeCachedRecipePayload(hit.data, {
    videoDurationSeconds,
  });

  if (changed) {
    await persistNormalizedCacheHit(
        hit.hash,
        normalizedData,
        options.writeCacheHit,
    );
  }

  return {normalizedData, changed};
}

/**
 * Persists parsed recipe entries into `parsed_cache` for each canonical/shortlink hash.
 *
 * @param {Array<string>} hashes Candidate SHA-256 hashes.
 * @param {Object} result Parsed recipe response payload.
 * @param {string} canonicalUrl Canonical URL for this recipe.
 * @return {Promise<void>}
 */
async function writeParsedCacheByHashes(hashes, result, canonicalUrl) {
  if (!db || typeof db.collection !== "function") return;
  const uniqueHashes = dedupeStrings(hashes).filter((h) => /^[a-f0-9]{64}$/.test(h));
  if (uniqueHashes.length === 0) return;

  const payload = buildParsedCachePayload(result, canonicalUrl);
  if (!payload) return;

  await Promise.allSettled(
      uniqueHashes.map((hash) =>
        db.collection("parsed_cache").doc(hash).set(payload),
      ),
  );
}

/**
 * Runs Gemini content generation via Remote Config model routing with JSON response parsing.
 *
 * @param {GoogleGenerativeAI} genAI Generative AI client.
 * @param {Array<Object>} parts Request parts (fileData, inlineData, text).
 * @param {Object=} options Model router options (`{task}`).
 * @return {Promise<Object>}
 */
async function invokeGeminiRecipeExtraction(genAI, parts, options) {
  const task = options && options.task ? options.task : "balanced";
  const {result} = await runWithModelFallback(task, async (modelName) => {
    const model = genAI.getGenerativeModel({
      model: modelName,
      generationConfig: {
        responseMimeType: "application/json",
        maxOutputTokens: 16384,
      },
    });
    return model.generateContent(parts);
  });
  const text = result.response.text();
  try {
    return JSON.parse(cleanGeminiJson(text));
  } catch (parseError) {
    logger.warn("Gemini JSON parse failed", {
      message: parseError.message,
      raw: text.substring(0, 500),
    });
    return needsMoreContent();
  }
}

/**
 * Runs deterministic Schema.org / JSON-LD / microdata extraction without
 * invoking Gemini, caching successful extractions via sendCachedSuccessResponse.
 *
 * @param {Object} params Request and canonical cache context.
 * @param {Object=} deps Injectable dependencies for testing.
 * @return {Promise<Object>}
 */
async function executeSchemaOnlyScrape(
    {
      url,
      canonicalUrlForResponse,
      initialCacheHashes = [],
      cacheHashesToWrite = [],
    },
    deps = {},
) {
  const scrapeStandardPage = deps.scrapeStandardPage || scrapeStandardPageEvidence;
  const readCache = deps.readCache || readParsedCacheByHashes;
  const sendCachedSuccess = deps.sendCachedSuccessResponse;
  const noSchemaPayload = {
    needsMoreContent: true,
    schemaOnly: true,
    reason: "No deterministic Schema.org recipe found.",
  };

  if (isYouTubeUrl(url) || isVideoSocialUrl(url) || isDirectMediaUrl(url)) {
    return {matched: false, payload: noSchemaPayload};
  }

  let nextCanonicalUrl = canonicalUrlForResponse;
  let scrapedStandard = null;
  try {
    scrapedStandard = await scrapeStandardPage(url);
  } catch (err) {
    logger.warn("Schema-only standard page scraping failed", {
      url,
      message: err && err.message ? err.message : String(err),
    });
    return {matched: false, payload: noSchemaPayload};
  }

  if (scrapedStandard && scrapedStandard.resolvedUrl) {
    const resolvedCanon = canonicalizeRecipeUrl(scrapedStandard.resolvedUrl);
    if (resolvedCanon) {
      nextCanonicalUrl = resolvedCanon.canonicalUrl || nextCanonicalUrl;
      if (!cacheHashesToWrite.includes(resolvedCanon.cacheHash)) {
        cacheHashesToWrite.push(resolvedCanon.cacheHash);
      }
      const postHashes = [resolvedCanon.cacheHash, resolvedCanon.legacyHash].filter(
          (h) => h && !initialCacheHashes.includes(h),
      );
      if (postHashes.length > 0) {
        const resolvedHit = await readCache(postHashes);
        if (resolvedHit) {
          const {normalizedData} = await normalizeAndRefreshCacheHit(resolvedHit, {
            url: scrapedStandard.resolvedUrl || url,
            fetchYouTubeMetadata: deps.fetchYouTubeMetadata,
            writeCacheHit: deps.writeCacheHit,
          });
          return {
            matched: true,
            cacheHit: true,
            payload: {
              ...normalizedData,
              needsMoreContent: false,
              canonicalUrl: normalizedData.canonicalUrl || nextCanonicalUrl,
              cacheHit: true,
            },
          };
        }
      }
    }
  }

  if (
    scrapedStandard &&
    scrapedStandard.schemaRecipe &&
    hasRecipeResult(scrapedStandard.schemaRecipe)
  ) {
    if (typeof sendCachedSuccess === "function") {
      const responsePayload = await sendCachedSuccess(
          scrapedStandard.schemaRecipe,
          nextCanonicalUrl,
      );
      return {matched: true, cacheHit: false, payload: responsePayload};
    }
    return {
      matched: true,
      cacheHit: false,
      schemaRecipe: scrapedStandard.schemaRecipe,
      canonicalUrl: nextCanonicalUrl,
    };
  }

  return {matched: false, payload: noSchemaPayload};
}

const scrapevideometadata = onRequest(
    {
      cors: true,
      timeoutSeconds: 540,
      memory: "2GiB",
      region: "us-central1",
      secrets: [geminiApiKey],
      concurrency: 10,
      maxInstances: 10,
    },
    async (req, res) => {
      const userToken = await verifyServerAuth(req, true);
      if (!userToken) {
        return res.status(401).json({
          needsMoreContent: true,
          reason: "Unauthorized: Valid authentication and App Check tokens required.",
        });
      }

      const {
        url,
        sharedText,
        schemaOnly,
        creditLedgerId,
        creditAccountId,
        creditPeriodId,
      } = req.body || {};
      const isSchemaOnly = schemaOnly === true;

      if (!url) {
        return res.status(400).json({
          needsMoreContent: true,
          reason: "Missing URL.",
        });
      }

      try {
        await assertSafeExternalUrl(url);
      } catch (_) {
        return res.status(400).json({
          needsMoreContent: true,
          reason: "invalid_or_disallowed_url",
        });
      }

      const initialCanonical = canonicalizeRecipeUrl(url);
      const cacheHashesToWrite = [];
      const initialCacheHashes = [];
      if (initialCanonical) {
        initialCacheHashes.push(initialCanonical.cacheHash, initialCanonical.legacyHash);
        cacheHashesToWrite.push(initialCanonical.cacheHash);
      }

      const preScrapeCacheHit = await readParsedCacheByHashes(initialCacheHashes);
      if (preScrapeCacheHit) {
        logger.info(`Server parsed_cache hit for URL before scrape: ${url}`);
        const {normalizedData} = await normalizeAndRefreshCacheHit(preScrapeCacheHit, {url});
        return res.status(200).json({
          ...normalizedData,
          needsMoreContent: false,
          canonicalUrl:
            normalizedData.canonicalUrl ||
            (initialCanonical && initialCanonical.canonicalUrl) ||
            url,
          cacheHit: true,
        });
      }

      let isYouTube = isYouTubeUrl(url);
      let videoId = isYouTube ? extractYouTubeVideoId(url) : "";
      let normalizedUrl =
        isYouTube && videoId ?
          `https://www.youtube.com/watch?v=${videoId}` :
          (initialCanonical && initialCanonical.canonicalUrl) || url;

      let canonicalUrlForResponse = normalizedUrl;

      const sendCachedSuccessResponse = async (payload, canonicalOverride = null) => {
        const resolvedCanonical = canonicalOverride || canonicalUrlForResponse;
        const finalPayload = Object.assign({}, payload, {
          needsMoreContent: false,
          canonicalUrl: resolvedCanonical,
          cacheHit: false,
        });
        await writeParsedCacheByHashes(
            cacheHashesToWrite,
            finalPayload,
            resolvedCanonical,
        );
        return res.status(200).json(finalPayload);
      };

      if (isSchemaOnly) {
        logger.info(`Schema-only deterministic scrape requested for: ${url}`);
        let sentViaCacheHelper = false;
        const schemaOutcome = await executeSchemaOnlyScrape(
            {
              url,
              canonicalUrlForResponse,
              initialCacheHashes,
              cacheHashesToWrite,
            },
            {
              scrapeStandardPage: scrapeStandardPageEvidence,
              readCache: readParsedCacheByHashes,
              sendCachedSuccessResponse: async (recipePayload, resolvedCanonical) => {
                sentViaCacheHelper = true;
                return sendCachedSuccessResponse(recipePayload, resolvedCanonical);
              },
            },
        );
        if (sentViaCacheHelper) {
          return schemaOutcome.payload;
        }
        return res.status(200).json(schemaOutcome.payload);
      }

      const apiKey = geminiApiKey.value();

      if (!apiKey) {
        logger.error("Backend Error: GEMINI_API_KEY is missing");

        return res.status(500).json({
          needsMoreContent: true,
          reason: "Server configuration error.",
        });
      }

      const creditAction = isVideoSocialUrl(url) || isDirectVideoFileUrl(url) ?
        "recipe_video_import" :
        "recipe_web_import";
      const creditResult = await consumeOrSpendAiCredit({
        uid: userToken.uid,
        action: creditAction,
        sourceId: String(url).slice(0, 240),
        creditLedgerId: typeof creditLedgerId === "string" ? creditLedgerId : "",
        creditAccountId: typeof creditAccountId === "string" ? creditAccountId : "",
        creditPeriodId: typeof creditPeriodId === "string" ? creditPeriodId : "",
        isGuest: isAnonymousGuestToken(userToken),
        deviceToken: req.get("x-device-token") || "",
        fingerprint: req.get("x-device-fingerprint") || "",
        ip: req.get("x-forwarded-for") || req.ip || "",
      });
      if (!creditResult.allowed) {
        return res.status(creditResult.status || 402).json({
          needsMoreContent: true,
          code: creditResult.code || creditResult.reason || "insufficient_credits",
          reason: creditResult.reason || "insufficient_credits",
          isGuest: Boolean(creditResult.isGuest),
        });
      }

      const refundIfServerSpent = async () => {
        if (creditResult.spentByServer) {
          await refundServerSpentAiCredit({
            uid: userToken.uid,
            creditResult,
          }).catch((refundErr) => {
            logger.warn("Auto-refund for server-spent AI credit failed", {
              message: refundErr.message,
            });
          });
        }
      };

      const genAI = new GoogleGenerativeAI(apiKey);
      const fileManager = new GoogleAIFileManager(apiKey);

      logger.info(`Starting universal recipe ingestion pipeline for: ${url}`);

      const uploadedFiles = [];
      let useNativeYouTubeUri = false;
      let nativeYouTubeUrl = "";
      let inlineImageParts = [];
      let scrapedStandard = null;
      let proxyData = null;

      const socialUploadExtra = isVideoSocialUrl(url) ?
        {fallbackMode: "social_media_upload"} :
        null;

      const checkResolvedCanonicalCache = async (resolvedUrl) => {
        const resolvedCanon = canonicalizeRecipeUrl(resolvedUrl);
        if (!resolvedCanon) return null;
        canonicalUrlForResponse = resolvedCanon.canonicalUrl || canonicalUrlForResponse;
        if (!cacheHashesToWrite.includes(resolvedCanon.cacheHash)) {
          cacheHashesToWrite.push(resolvedCanon.cacheHash);
        }
        const postHashes = [resolvedCanon.cacheHash, resolvedCanon.legacyHash].filter(
            (h) => h && !initialCacheHashes.includes(h),
        );
        if (postHashes.length === 0) return null;
        return readParsedCacheByHashes(postHashes);
      };

      let promptEvidence = `SOURCE URL: ${normalizedUrl}\n`;

      try {
        let hasReadableEvidence = false;
        let hasMultimodalEvidence = false;
        const candidateVideoUrls = [];
        const candidateAudioUrls = [];
        const candidateCarouselImages = [];
        let resolvedPlayableVideoUrl = "";
        let resolvedVideoDurationSeconds = null;
        let ytAuthor = "";
        const directPdfUrl = isDirectPdfFileUrl(url) ? url : "";
        const directAudioUrl = isDirectAudioFileUrl(url) ? url : "";
        const directImageUrl = isDirectImageFileUrl(url) ? url : "";

        if (sharedText && typeof sharedText === "string" && sharedText.trim()) {
          promptEvidence += `USER SHARED CAPTION:\n${sharedText.trim()}\n`;
          hasReadableEvidence = true;
        }

        // PATH 1: Direct Video / Audio / Image / PDF URL
        if (isDirectVideoFileUrl(url)) {
          logger.info("PATH 1 Direct video file URL detected.");
          candidateVideoUrls.push(url);
          resolvedPlayableVideoUrl = url;
        } else if (directAudioUrl) {
          logger.info("PATH 1 Direct audio file URL detected.");
          const audioUpload = await uploadMediaForGemini(
              directAudioUrl,
              url,
              fileManager,
              "audio/mpeg",
          );
          uploadedFiles.push(audioUpload);
          hasMultimodalEvidence = true;
        } else if (directPdfUrl) {
          logger.info("PATH 1 Direct PDF file URL detected.");
          const pdfUpload = await uploadMediaForGemini(
              directPdfUrl,
              url,
              fileManager,
              "application/pdf",
          );
          uploadedFiles.push(pdfUpload);
          hasMultimodalEvidence = true;
        } else if (directImageUrl) {
          logger.info("PATH 1 Direct image URL detected.");
          inlineImageParts = await fetchInlineImagesForGemini([directImageUrl], url, 1);
          if (inlineImageParts.length > 0) {
            hasMultimodalEvidence = true;
          }
        } else if (isYouTube) {
          // PATH 2: YouTube (keep winning native YouTube + transcript + oEmbed pipeline)
          logger.info("PATH 2 YouTube: transcript, HTML captionTracks, metadata, native fileUri");

          const [ytMetaSettled, oEmbedSettled] = await Promise.allSettled([
            videoId ? fetchYouTubeMetadataAndTranscript(videoId) : Promise.resolve(null),
            fetchYouTubeOEmbed(normalizedUrl),
          ]);

          if (ytMetaSettled.status === "fulfilled" && ytMetaSettled.value) {
            const ytData = ytMetaSettled.value;
            if (ytData.title) {
              promptEvidence += `TITLE: ${ytData.title}\n`;
              hasReadableEvidence = true;
            }
            if (ytData.author) {
              ytAuthor = ytData.author;
              promptEvidence += `AUTHOR: ${ytData.author}\n`;
              hasReadableEvidence = true;
            }
            if (
              typeof ytData.durationSeconds === "number" &&
              ytData.durationSeconds > 0
            ) {
              resolvedVideoDurationSeconds = ytData.durationSeconds;
              promptEvidence +=
                `VIDEO DURATION: ${resolvedVideoDurationSeconds} seconds ` +
                `(STRICT RULE: output videoTimestamp and videoEndTimestamp as TOTAL ` +
                `INTEGER SECONDS using MM*60+SS, e.g. 6:08 -> 368 NOT 608; every step ` +
                `MUST progress chronologically with 0 <= videoTimestamp < ${resolvedVideoDurationSeconds} ` +
                `and videoTimestamp < videoEndTimestamp <= ${resolvedVideoDurationSeconds} or null; ` +
                `never invent timestamps past the end of the video).\n`;
            }
            if (ytData.description) {
              promptEvidence += `DESCRIPTION:\n${ytData.description}\n`;
              hasReadableEvidence = true;
            }
            if (ytData.transcript) {
              promptEvidence += `VIDEO TRANSCRIPT:\n${ytData.transcript}\n`;
              hasReadableEvidence = true;
              logger.info("Successfully fetched YouTube captions.");
            }
          }

          if (oEmbedSettled.status === "fulfilled" && oEmbedSettled.value) {
            const oEmbed = oEmbedSettled.value;
            if (oEmbed.title && !promptEvidence.includes("TITLE:")) {
              promptEvidence += `TITLE: ${oEmbed.title}\n`;
              hasReadableEvidence = true;
            }
            if (oEmbed.author_name && !ytAuthor) {
              ytAuthor = String(oEmbed.author_name).trim();
            }
            if (oEmbed.author_name && !promptEvidence.includes("AUTHOR:")) {
              promptEvidence += `AUTHOR: ${oEmbed.author_name}\n`;
              hasReadableEvidence = true;
            }
            if (oEmbed.thumbnail_url) {
              promptEvidence += `THUMBNAIL: ${oEmbed.thumbnail_url}\n`;
              hasReadableEvidence = true;
            }
          }

          if (videoId) {
            useNativeYouTubeUri = true;
            nativeYouTubeUrl = normalizedUrl;
            hasMultimodalEvidence = true;
          }
        } else if (isVideoSocialUrl(url)) {
          // PATH 3: Non-YouTube Social / Video Platform (ToS-safe extractors FIRST!)
          logger.info("PATH 3 Social/Video platform extraction triggered first.");
          proxyData = await fetchProxyMetadata(url);

          if (proxyData && proxyData.resolvedUrl) {
            const resolvedHit = await checkResolvedCanonicalCache(proxyData.resolvedUrl);
            if (resolvedHit) {
              logger.info(`Server parsed_cache hit after shortlink resolution: ${proxyData.resolvedUrl}`);
              const {normalizedData} = await normalizeAndRefreshCacheHit(resolvedHit, {
                url: proxyData.resolvedUrl,
              });
              return res.status(200).json({
                ...normalizedData,
                needsMoreContent: false,
                canonicalUrl: normalizedData.canonicalUrl || canonicalUrlForResponse,
                cacheHit: true,
              });
            }
          }

          if (proxyData) {
            const proxyEvidence = proxyDataToEvidence(proxyData);
            if (proxyEvidence.trim()) {
              promptEvidence += `\n${proxyEvidence}\n`;
              hasReadableEvidence = true;
            }

            candidateVideoUrls.push(...findDirectVideoUrls(proxyData));
            if (proxyData.videoUrl && isPlayableVideoStreamUrl(proxyData.videoUrl)) {
              resolvedPlayableVideoUrl = proxyData.videoUrl;
            }
            if (Array.isArray(proxyData.audioUrls)) {
              candidateAudioUrls.push(...proxyData.audioUrls);
            }
            if (Array.isArray(proxyData.carouselImages)) {
              candidateCarouselImages.push(...proxyData.carouselImages);
            }

            // Follow outbound YouTube or recipe blog links (e.g. Pinterest pins & Reddit link posts)
            if (proxyData.outboundUrl) {
              if (isYouTubeUrl(proxyData.outboundUrl)) {
                const outYtId = extractYouTubeVideoId(proxyData.outboundUrl);
                if (outYtId) {
                  isYouTube = true;
                  videoId = outYtId;
                  normalizedUrl = `https://www.youtube.com/watch?v=${outYtId}`;
                  useNativeYouTubeUri = true;
                  nativeYouTubeUrl = normalizedUrl;
                  hasMultimodalEvidence = true;
                  const ytData = await fetchYouTubeMetadataAndTranscript(outYtId);
                  if (
                    typeof ytData.durationSeconds === "number" &&
                    ytData.durationSeconds > 0
                  ) {
                    resolvedVideoDurationSeconds = ytData.durationSeconds;
                    promptEvidence +=
                      `VIDEO DURATION: ${resolvedVideoDurationSeconds} seconds ` +
                      `(STRICT RULE: output videoTimestamp and videoEndTimestamp as TOTAL ` +
                      `INTEGER SECONDS using MM*60+SS, e.g. 6:08 -> 368 NOT 608; every step ` +
                      `MUST progress chronologically with 0 <= videoTimestamp < ${resolvedVideoDurationSeconds} ` +
                      `and videoTimestamp < videoEndTimestamp <= ${resolvedVideoDurationSeconds} or null).\n`;
                  }
                  if (ytData.description) promptEvidence += `\nLINKED VIDEO DESCRIPTION:\n${ytData.description}\n`;
                  if (ytData.transcript) promptEvidence += `\nVIDEO TRANSCRIPT:\n${ytData.transcript}\n`;
                  hasReadableEvidence = true;
                }
              } else if (!hasCompleteTextRecipeEvidence(promptEvidence)) {
                try {
                  scrapedStandard = await scrapeStandardPageEvidence(proxyData.outboundUrl);
                  if (
                    scrapedStandard &&
                    scrapedStandard.schemaRecipe &&
                    hasRecipeResult(scrapedStandard.schemaRecipe)
                  ) {
                    logger.info("Recovered complete Schema.org recipe from outbound social link.");
                    return await sendCachedSuccessResponse(scrapedStandard.schemaRecipe);
                  }
                  if (scrapedStandard && scrapedStandard.evidence) {
                    promptEvidence += `\nLINKED RECIPE PAGE:\n${scrapedStandard.evidence}\n`;
                    hasReadableEvidence = true;
                  }
                } catch (_) {
                  // Continue with social evidence.
                }
              }
            }
          }
        } else {
          // PATH 4: General Web Page / Food Blog / Article / Unknown URL
          logger.info("PATH 4 Direct HTML/JSON/Media extraction.");
          try {
            scrapedStandard = await scrapeStandardPageEvidence(url);

            if (scrapedStandard && scrapedStandard.detectedMediaContentType) {
              const ct = scrapedStandard.detectedMediaContentType;
              const mediaTarget = scrapedStandard.resolvedUrl || url;
              if (ct.startsWith("video/")) {
                candidateVideoUrls.push(mediaTarget);
                resolvedPlayableVideoUrl = mediaTarget;
              } else if (ct.startsWith("audio/")) {
                const audioUpload = await uploadMediaForGemini(mediaTarget, url, fileManager, ct);
                uploadedFiles.push(audioUpload);
                hasMultimodalEvidence = true;
              } else if (ct === "application/pdf") {
                const pdfUpload = await uploadMediaForGemini(mediaTarget, url, fileManager, ct);
                uploadedFiles.push(pdfUpload);
                hasMultimodalEvidence = true;
              } else if (ct.startsWith("image/")) {
                inlineImageParts = await fetchInlineImagesForGemini([mediaTarget], url, 1);
                if (inlineImageParts.length > 0) hasMultimodalEvidence = true;
              }
            } else {
              if (
                scrapedStandard &&
                scrapedStandard.evidence &&
                scrapedStandard.evidence.trim()
              ) {
                promptEvidence += scrapedStandard.evidence;
                hasReadableEvidence = true;
              }
              if (scrapedStandard && Array.isArray(scrapedStandard.directVideoUrls)) {
                candidateVideoUrls.push(...scrapedStandard.directVideoUrls);
              }
              if (scrapedStandard && scrapedStandard.directVideoUrl) {
                candidateVideoUrls.push(scrapedStandard.directVideoUrl);
                if (!resolvedPlayableVideoUrl && isPlayableVideoStreamUrl(scrapedStandard.directVideoUrl)) {
                  resolvedPlayableVideoUrl = scrapedStandard.directVideoUrl;
                }
              }
              if (scrapedStandard && scrapedStandard.embeddedYouTubeUrl && !useNativeYouTubeUri) {
                nativeYouTubeUrl = scrapedStandard.embeddedYouTubeUrl;
              }
              if (
                scrapedStandard &&
                scrapedStandard.schemaRecipe &&
                hasRecipeResult(scrapedStandard.schemaRecipe)
              ) {
                logger.info("Direct Schema.org recipe successfully parsed from page evidence.");
                return await sendCachedSuccessResponse(scrapedStandard.schemaRecipe);
              }
            }
          } catch (scrapeError) {
            logger.warn("Standard page scraping failed or blocked", {
              message: scrapeError.message,
            });
          }
        }

        // Helper to attach downloadable video (+ Reddit audio) or carousel images or embedded YouTube
        const attachAvailableVisualMedia = async () => {
          if (hasMultimodalEvidence) return true;

          // 1. Embedded YouTube video on a blog/article
          if (nativeYouTubeUrl && !useNativeYouTubeUri) {
            useNativeYouTubeUri = true;
            hasMultimodalEvidence = true;
            return true;
          }

          // 2. Downloadable direct video stream -> Gemini File API
          if (candidateVideoUrls.length > 0) {
            const videoResult = await uploadFirstWorkingVideo(
                candidateVideoUrls,
                url,
                fileManager,
            );
            if (videoResult.uploadedFile) {
              uploadedFiles.push(videoResult.uploadedFile);
              resolvedPlayableVideoUrl = resolvedPlayableVideoUrl || videoResult.directVideoUrl;
              hasMultimodalEvidence = true;

              // Attach companion audio track (e.g. Reddit v.redd.it separate DASH audio)
              for (const audioUrl of dedupeStrings(candidateAudioUrls).slice(0, 2)) {
                try {
                  const audioUpload = await uploadMediaForGemini(
                      audioUrl,
                      url,
                      fileManager,
                      "audio/mp4",
                  );
                  uploadedFiles.push(audioUpload);
                  logger.info("Attached companion audio track alongside video.");
                  break;
                } catch (_) {
                  // Optional audio track not present.
                }
              }
              return true;
            }
          }

          // 3. Photo carousel / recipe card images -> Gemini Vision inlineData
          if (candidateCarouselImages.length > 0) {
            inlineImageParts = await fetchInlineImagesForGemini(
                candidateCarouselImages,
                url,
                MAX_INLINE_IMAGES,
            );
            if (inlineImageParts.length > 0) {
              hasMultimodalEvidence = true;
              logger.info(
                  `Attached ${inlineImageParts.length} carousel/recipe images for visual extraction.`,
              );
              return true;
            }
          }

          return false;
        };

        // Always attach visual/multimodal media up front for direct video URLs OR whenever
        // text evidence is NOT already a complete recipe (ingredients + measurements + steps).
        const textAlreadyComplete = hasCompleteTextRecipeEvidence(promptEvidence);
        if (
          isDirectVideoFileUrl(url) ||
          (!textAlreadyComplete &&
            (candidateVideoUrls.length > 0 ||
              candidateCarouselImages.length > 0 ||
              Boolean(nativeYouTubeUrl)))
        ) {
          await attachAvailableVisualMedia();
        }

        const hasKeywords = hasRecipeKeywords(promptEvidence);
        if (!hasMultimodalEvidence && (!hasReadableEvidence || !hasKeywords)) {
          if (
            scrapedStandard &&
            scrapedStandard.schemaRecipe &&
            hasRecipeResult(scrapedStandard.schemaRecipe)
          ) {
            return await sendCachedSuccessResponse(scrapedStandard.schemaRecipe);
          }
          logger.info(
              "No multimodal media available and text evidence lacks recipe signals. Rejecting to prevent hallucination.",
          );
          await refundIfServerSpent();
          return res.status(200).json(
              needsMoreContent(
                  "Slera could not read enough recipe details from this link.",
                  socialUploadExtra,
              ),
          );
        }

        const buildContentParts = () => {
          const parts = [];
          for (const uploaded of uploadedFiles) {
            parts.push({
              fileData: {
                mimeType: uploaded.file.mimeType,
                fileUri: uploaded.file.uri,
              },
            });
          }
          if (uploadedFiles.length === 0 && useNativeYouTubeUri && nativeYouTubeUrl) {
            parts.push({
              fileData: {
                mimeType: "video/mp4",
                fileUri: nativeYouTubeUrl,
              },
            });
          }
          for (const imgPart of inlineImageParts) {
            parts.push(imgPart);
          }

          let finalPrompt = `${SYSTEM_PROMPT}\n\nEVIDENCE:\n${promptEvidence}`;
          if (uploadedFiles.length > 0 || useNativeYouTubeUri) {
            finalPrompt +=
              "\n\nA video/audio/document file is attached. Inspect it carefully for " +
              "visible recipe text, on-screen overlays, spoken instructions, ingredients, " +
              "quantities, timers, step timestamps, and cooking steps. Only use what is visible or audible.";
          }
          if (inlineImageParts.length > 0) {
            finalPrompt +=
              `\n\n${inlineImageParts.length} image(s) from this post are attached. ` +
              "Read ALL text, ingredient lists, measurements, and cooking steps shown in the images.";
          }
          parts.push({text: finalPrompt});
          return {parts, finalPrompt};
        };

        let recipeJson = null;
        let lastModelError = null;
        const firstAttempt = buildContentParts();

        const geminiTask = (hasMultimodalEvidence || useNativeYouTubeUri) ?
          "multimodal" :
          "balanced";
        try {
          recipeJson = await invokeGeminiRecipeExtraction(
              genAI,
              firstAttempt.parts,
              {task: geminiTask},
          );
        } catch (modelErr) {
          lastModelError = modelErr;
          logger.warn(`Primary Gemini attempt failed: ${modelErr.message}`);
        }

        // YouTube native fileUri failure fallback -> text-only transcript/description pass
        if (!recipeJson && useNativeYouTubeUri && promptEvidence.trim()) {
          logger.info("Native YouTube fileUri failed; trying text-only fallback.");
          try {
            recipeJson = await invokeGeminiRecipeExtraction(
                genAI,
                [{text: firstAttempt.finalPrompt}],
                {task: "balanced"},
            );
          } catch (fallbackErr) {
            lastModelError = fallbackErr;
          }
        }

        // AUTOMATIC ESCALATION RETRY:
        // If the first pass was text-only and returned needsMoreContent (or empty recipe),
        // AND we have unattached video/carousel images/embedded YouTube, attach them and retry!
        if (
          (!recipeJson || !hasRecipeResult(recipeJson)) &&
          !hasMultimodalEvidence &&
          (candidateVideoUrls.length > 0 ||
            candidateCarouselImages.length > 0 ||
            Boolean(nativeYouTubeUrl))
        ) {
          logger.info(
              "Text-only pass did not yield a complete recipe; escalating to multimodal media inspection.",
          );
          const attached = await attachAvailableVisualMedia();
          if (attached) {
            try {
              const escalated = buildContentParts();
              recipeJson = await invokeGeminiRecipeExtraction(
                  genAI,
                  escalated.parts,
                  {task: "multimodal"},
              );
            } catch (escErr) {
              lastModelError = escErr;
              logger.warn(`Escalated multimodal Gemini attempt failed: ${escErr.message}`);
            }
          }
        }

        if (!recipeJson) {
          throw lastModelError || new Error("All Gemini extraction attempts failed.");
        }

        const isInvalid =
          !hasRecipeResult(recipeJson) &&
          recipeJson.needsMoreContent !== true;

        if (isInvalid) {
          if (
            scrapedStandard &&
            scrapedStandard.schemaRecipe &&
            hasRecipeResult(scrapedStandard.schemaRecipe)
          ) {
            return await sendCachedSuccessResponse(scrapedStandard.schemaRecipe);
          }
          recipeJson = needsMoreContent(INSUFFICIENT_REASON, socialUploadExtra);
        }

        if (recipeJson && recipeJson.needsMoreContent !== true) {
          let resolvedVideoUrl = null;
          if (isYouTube && normalizedUrl) {
            resolvedVideoUrl = normalizedUrl;
          } else if (nativeYouTubeUrl && isYouTubeUrl(nativeYouTubeUrl)) {
            resolvedVideoUrl = nativeYouTubeUrl;
          } else if (
            resolvedPlayableVideoUrl &&
            isPlayableVideoStreamUrl(resolvedPlayableVideoUrl)
          ) {
            resolvedVideoUrl = resolvedPlayableVideoUrl;
          } else if (
            recipeJson.videoUrl &&
            isPlayableVideoStreamUrl(recipeJson.videoUrl)
          ) {
            resolvedVideoUrl = recipeJson.videoUrl;
          }

          const resolvedAuthor =
            recipeJson.sourceAuthor ||
            ytAuthor ||
            (proxyData && (proxyData.author || proxyData.author_name)) ||
            (scrapedStandard && scrapedStandard.author) ||
            null;
          const fallbackThumb =
            (proxyData && (proxyData.thumbnailUrl || proxyData.thumbnail_url)) ||
            (candidateCarouselImages.length > 0 ? candidateCarouselImages[0] : null) ||
            (scrapedStandard &&
              Array.isArray(scrapedStandard.images) &&
              scrapedStandard.images[0]) ||
            null;

          const rawItems = extractRecipeItems(recipeJson);
          const normalizedItems = rawItems.map((entry) => {
            const itemVideo =
              resolvedVideoUrl ||
              (entry.videoUrl && isPlayableVideoStreamUrl(entry.videoUrl) ?
                entry.videoUrl :
                null);
            return {
              ...entry,
              videoUrl: itemVideo,
              videoDurationSeconds: resolvedVideoDurationSeconds || null,
              sourceAuthor: entry.sourceAuthor || resolvedAuthor,
              mainImageUrl: entry.mainImageUrl || fallbackThumb,
              thumbnailUrl: entry.thumbnailUrl || fallbackThumb,
              steps: normalizeStepClips(
                  entry.steps,
                  resolvedVideoDurationSeconds,
              ),
            };
          });

          if (normalizedItems.length > 0) {
            recipeJson = {
              ...normalizedItems[0],
              needsMoreContent: false,
              recipes: normalizedItems,
            };
            return await sendCachedSuccessResponse(recipeJson);
          } else {
            recipeJson = needsMoreContent(INSUFFICIENT_REASON, socialUploadExtra);
          }
        }

        if (recipeJson && recipeJson.needsMoreContent === true && socialUploadExtra && !recipeJson.fallbackMode) {
          recipeJson = Object.assign({}, recipeJson, socialUploadExtra);
        }

        if (recipeJson && recipeJson.needsMoreContent === true) {
          await refundIfServerSpent();
        }
        return res.status(200).json(recipeJson);
      } catch (error) {
        logger.error(`Scrape failed for URL: ${url}`, {
          message: error.message,
          stack: error.stack,
        });

        if (
          scrapedStandard &&
          scrapedStandard.schemaRecipe &&
          hasRecipeResult(scrapedStandard.schemaRecipe)
        ) {
          logger.info(
              "Recovered recipe from scraped Schema.org data despite Gemini error.",
          );
          return await sendCachedSuccessResponse(scrapedStandard.schemaRecipe);
        }

        await refundIfServerSpent();
        return res.status(200).json({
          needsMoreContent: true,
          reason: "Link currently unavailable for parsing.",
          ...(isVideoSocialUrl(url) ? {fallbackMode: "social_media_upload"} : {}),
          details: error.message,
          jsonLd:
            scrapedStandard && scrapedStandard.recipeLd ?
              scrapedStandard.recipeLd :
              null,
          rawEvidence: promptEvidence || null,
        });
      } finally {
        for (const uploaded of uploadedFiles) {
          await fileManager
              .deleteFile(uploaded.file.name)
              .catch((deleteError) => {
                logger.error("File deletion failed", {
                  message: deleteError.message,
                });
              });
        }
      }
    },
);

/**
 * Parses a numeric or `"HH:MM:SS"` / `"MM:SS"` / `"42s"` timestamp into
 * integer seconds along with whether colon notation was used.
 *
 * @param {*} rawVal Raw timestamp value.
 * @return {Object}
 */
function parseStepTimestampSeconds(rawVal) {
  if (rawVal === null || rawVal === undefined || rawVal === "" || typeof rawVal === "boolean") {
    return {seconds: null, fromColon: false};
  }
  if (typeof rawVal === "number") {
    return Number.isFinite(rawVal) && rawVal >= 0 ?
      {seconds: Math.floor(rawVal), fromColon: false} :
      {seconds: null, fromColon: false};
  }
  if (typeof rawVal === "string") {
    const str = rawVal.trim();
    if (!str) return {seconds: null, fromColon: false};
    if (/^\d+(?:\.\d+)?$/.test(str)) {
      const n = Number(str);
      return Number.isFinite(n) && n >= 0 ?
        {seconds: Math.floor(n), fromColon: false} :
        {seconds: null, fromColon: false};
    }
    const hmsMatch = str.match(/^(\d{1,2}):(\d{1,2}):(\d{1,2})(?:\.\d+)?$/);
    if (hmsMatch) {
      const h = Number(hmsMatch[1]);
      const m = Number(hmsMatch[2]);
      const s = Number(hmsMatch[3]);
      if (m < 60 && s < 60) {
        return {seconds: h * 3600 + m * 60 + s, fromColon: true};
      }
      return {seconds: null, fromColon: true};
    }
    const msMatch = str.match(/^(\d{1,3}):(\d{1,2})(?:\.\d+)?$/);
    if (msMatch) {
      const m = Number(msMatch[1]);
      const s = Number(msMatch[2]);
      if (s < 60) {
        return {seconds: m * 60 + s, fromColon: true};
      }
      return {seconds: null, fromColon: true};
    }
    const secSuffixMatch = str.match(/^(\d+(?:\.\d+)?)\s*s$/i);
    if (secSuffixMatch) {
      const n = Number(secSuffixMatch[1]);
      return Number.isFinite(n) && n >= 0 ?
        {seconds: Math.floor(n), fromColon: false} :
        {seconds: null, fromColon: false};
    }
  }
  return {seconds: null, fromColon: false};
}

/**
 * Normalizes per-step clip bounds so end timestamps strictly follow starts,
 * converts colon-dropped `MMSS` integers (including exact-minute `MM00`),
 * cleans up backwards jumps, and clamps against `maxDurationSeconds` when known.
 * When a step has a valid start timestamp without an explicit end timestamp,
 * falls back to the next chronologically valid step's start timestamp or `null`.
 *
 * @param {Array<Object>=} rawSteps Parsed steps array.
 * @param {number|null=} maxDurationSeconds Optional upper bound in seconds.
 * @return {Array<Object>}
 */
function normalizeStepClips(rawSteps, maxDurationSeconds = null) {
  if (!Array.isArray(rawSteps)) return [];

  const maxSec =
    typeof maxDurationSeconds === "number" &&
    Number.isFinite(maxDurationSeconds) &&
    maxDurationSeconds > 0 ?
      Math.floor(maxDurationSeconds) :
      null;

  const toMmSs = (val) => {
    if (val === null || !Number.isInteger(val) || val < 100 || val % 100 >= 60) {
      return null;
    }
    const converted = Math.floor(val / 100) * 60 + (val % 100);
    return converted < val ? converted : null;
  };

  const parsed = rawSteps.map((step) => {
    if (!step || typeof step !== "object") {
      return {step, nonObject: true};
    }
    const startParsed = parseStepTimestampSeconds(step.videoTimestamp);
    const endParsed = parseStepTimestampSeconds(step.videoEndTimestamp);
    return {
      step,
      nonObject: false,
      start: startParsed.seconds,
      startFromColon: startParsed.fromColon,
      startWasMmSs: false,
      end: endParsed.seconds,
      endFromColon: endParsed.fromColon,
    };
  });

  for (let i = 0; i < parsed.length; i++) {
    const item = parsed[i];
    if (item.nonObject) continue;

    if (item.start !== null && !item.startFromColon) {
      const mmssStart = toMmSs(item.start);
      if (mmssStart !== null && (maxSec === null || mmssStart < maxSec)) {
        let prevValidStart = null;
        for (let k = i - 1; k >= 0; k--) {
          const cand = parsed[k];
          if (!cand.nonObject && cand.start !== null && (maxSec === null || cand.start < maxSec)) {
            prevValidStart = cand.start;
            break;
          }
        }
        let nextValidStart = null;
        for (let k = i + 1; k < parsed.length; k++) {
          const cand = parsed[k];
          if (!cand.nonObject && cand.start !== null && (maxSec === null || cand.start < maxSec)) {
            nextValidStart = cand.start;
            break;
          }
        }
        const exceedsMax = maxSec !== null && item.start >= maxSec;
        const breaksOrderWithNext =
          nextValidStart !== null &&
          item.start > nextValidStart &&
          mmssStart <= nextValidStart &&
          (prevValidStart === null || mmssStart >= prevValidStart);
        if ((exceedsMax && item.start >= 600) || breaksOrderWithNext) {
          item.start = mmssStart;
          item.startWasMmSs = true;
        }
      }
    }

    if (item.start !== null && item.end !== null && !item.endFromColon) {
      const mmssEnd = toMmSs(item.end);
      const exceedsMax = maxSec !== null && item.end > maxSec;
      if (
        mmssEnd !== null &&
        mmssEnd > item.start &&
        (maxSec === null || mmssEnd <= maxSec) &&
        ((exceedsMax && (item.end >= 600 || item.startWasMmSs)) ||
          (maxSec === null && item.startWasMmSs))
      ) {
        item.end = mmssEnd;
      }
    }
  }

  let prevStart = null;
  const cleaned = parsed.map((item) => {
    if (item.nonObject) return item.step;

    let start = item.start;
    let end = item.end;

    if (start !== null && maxSec !== null && start >= maxSec) {
      start = null;
      end = null;
    } else if (start !== null && prevStart !== null) {
      if (start < prevStart - 2) {
        start = null;
        end = null;
      } else if (start < prevStart) {
        start = prevStart;
      }
    }

    if (start === null) {
      end = null;
    } else {
      prevStart = start;
      if (end !== null) {
        if (maxSec !== null && end > maxSec) {
          end = maxSec;
        }
        if (end <= start) {
          end = null;
        }
      }
    }

    return Object.assign({}, item.step, {
      videoTimestamp: start,
      videoEndTimestamp: end,
    });
  });

  for (let i = 0; i < cleaned.length - 1; i++) {
    const cur = cleaned[i];
    if (!cur || typeof cur !== "object") continue;
    if (cur.videoTimestamp === null || cur.videoTimestamp === undefined) {
      continue;
    }
    if (cur.videoEndTimestamp !== null && cur.videoEndTimestamp !== undefined) {
      continue;
    }
    for (let j = i + 1; j < cleaned.length; j++) {
      const next = cleaned[j];
      const nextStart = next && next.videoTimestamp;
      if (
        typeof nextStart === "number" &&
        nextStart > cur.videoTimestamp &&
        (maxSec === null || nextStart <= maxSec)
      ) {
        cur.videoEndTimestamp = nextStart;
        break;
      }
    }
  }

  return cleaned;
}

module.exports = {
  scrapevideometadata,
  executeSchemaOnlyScrape,
  isSchemaRecipeType,
  findRecipeJsonLd,
  extractRecipeItems,
  hasRecipeResult,
  normalizeStepClips,
  normalizeCachedRecipePayload,
  normalizeAndRefreshCacheHit,
  buildParsedCachePayload,
  cleanParsedNutrition,
  stripDualUnitPrefix,
  fetchYouTubeMetadataHtmlFallback,
  dedupeCanonicalImageUrls,
  canonicalImageIdentity,
  parseIsoDurationSeconds,
  parseStructuredIngredientLine,
  extractTimersFromText,
  parseSchemaOrgRecipe,
  scrapeStandardPageEvidence,
  isYouTubeUrl,
  isVideoSocialUrl,
  isDirectVideoFileUrl,
  isDirectMediaUrl,
  isPlayableVideoStreamUrl,
  isDownloadableVideoFileUrl,
  unwrapLoginRedirectUrl,
  findDirectVideoUrls,
  findDirectVideoUrl,
  hasCompleteTextRecipeEvidence,
  parseSubtitleTextToTranscript,
  parseTikTokHtml,
  parseInstagramEmbedHtml,
  parseTwitterOEmbed,
  parseTwitterApiPayload,
  parseFacebookHtml,
  parseRedditListingJson,
  parsePinterestHtml,
  parseVimeoConfig,
  parseStreamablePayload,
  refererHeadersForUrl,
  extractYouTubeVideoId,
  extractYoutubeTranscriptPackageText,
  extractOutboundRecipeUrlFromText,
};
