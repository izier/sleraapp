const {onRequest} = require("firebase-functions/v2/https");
const {GoogleGenerativeAI} = require("@google/generative-ai");
const {GoogleAIFileManager} = require("@google/generative-ai/server");
const axios = require("axios");
const cheerio = require("cheerio");
const fs = require("fs");
const path = require("path");
const os = require("os");

const {YoutubeTranscript} = require("youtube-transcript");
const {logger, geminiApiKey, verifyServerAuth} = require("./config");

const MODEL_NAME = "gemini-3.8-flash";
const INSUFFICIENT_REASON =
  "This video does not provide enough readable recipe evidence.";

const SYSTEM_PROMPT = `
You are a precision recipe parser for the SLERA app.
Your goal is to extract a recipe from the provided video and/or text evidence.

CRITICAL RULES:
1. EVIDENCE ONLY: Use only the collected evidence from the source URL:
   accessible video/audio, transcript/captions, title, author,
   description/caption, visible page text, recipe JSON-LD, scraped images,
   or attached video evidence.
2. NO HALLUCINATION: Never invent ingredients, quantities, steps, cook times,
   temperatures, yields, servings, tags, or details that are not clearly
   present in the evidence.
3. NO INTERNAL KNOWLEDGE: Do not recognize a title or URL and fill in missing
   recipe details from memory.
4. UNIFORM JSON: Return ONLY valid JSON. No markdown.
5. IF INSUFFICIENT: If ingredients and steps are not clearly present in the
   evidence, return:
   {
     "needsMoreContent": true,
     "reason": "This video does not provide enough readable recipe evidence."
   }
6. SHORT VIDEO RULE: YouTube Shorts, TikToks, and Reels are valid. Do not
   reject them just because they are short. If ingredients and steps are
   visible, spoken, captioned, or described, extract them.
7. VIDEO FILE RULE: If a video file is attached, inspect the visible text,
   spoken audio, scene context, ingredients, quantities, timers, and steps.
   Only extract what is visible or audible.
8. TIMESTAMPS & STEP CLIPS: For video sources or timestamped transcripts (e.g. [42s]), populate each step's "videoTimestamp" (clip start time in integer seconds) and "videoEndTimestamp" (clip end time in integer seconds) whenever the evidence supports it, ensuring videoEndTimestamp > videoTimestamp. Do not invent timestamps. If the evidence provides step-specific video URLs or step-specific image URLs, extract them strictly into their respective step's "videoUrls" or "imageUrls" array. Set root "videoUrl" if a playable source video URL is present.
9. IMAGES: Extract the primary finished dish hero image into "mainImageUrl".
   Extract other high-level finished dish images into root-level "imageUrls".
   Extract step-by-step preparation or cooking instruction images strictly into
   their respective step's "imageUrls" array. Do NOT duplicate step-by-step
   images into the root-level "imageUrls" or "mainImageUrl".
   Only use real HTTP/HTTPS image URLs found in the evidence. Do not invent URLs.
10. TIMERS: Parse cooking/waiting durations into "timers" as integer seconds.
    For ranges, use the upper bound.
11. INGREDIENT COMPLETENESS: Extract every ingredient clearly present in the
    evidence. Do not omit spices, sauces, oils, garnish, or seasonings.
12. VARIATION PRIORITY: Parse the exact recipe variation from the evidence.
    Never replace it with a classic/original version from memory.

JSON SCHEMA:
{
  "needsMoreContent": false,
  "title": "",
  "sourceAuthor": "",
  "description": "",
  "mainImageUrl": "",
  "imageUrls": [],
  "videoUrl": "",
  "servings": 1,
  "ingredients": [
    {
      "name": "",
      "quantity": 0.0,
      "unit": "",
      "note": ""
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
`;

/**
 * @param {string=} reason User-facing explanation.
 * @return {{needsMoreContent: boolean, reason: string}}
 */
function needsMoreContent(reason = INSUFFICIENT_REASON) {
  return {
    needsMoreContent: true,
    reason,
  };
}

/**
 * @param {string} text Raw Gemini response text.
 * @return {string} JSON object text.
 */
function cleanGeminiJson(text) {
  const cleaned = text
      .replace(/```json/g, "")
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
 * @param {*} value Parsed response object.
 * @return {boolean}
 */
function hasRecipeResult(value) {
  return value &&
    value.needsMoreContent !== true &&
    Array.isArray(value.ingredients) &&
    value.ingredients.length > 0 &&
    Array.isArray(value.steps) &&
    value.steps.length > 0;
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
      .replace(/&nbsp;/g, " ");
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
      return JSON.parse(json);
    }
  }

  return null;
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
      "User-Agent":
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
        "AppleWebKit/537.36 (KHTML, like Gecko) " +
        "Chrome/120.0.0.0 Safari/537.36",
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

  return decodeHtmlEntities(String(data || ""))
      .replace(/<text[^>]*>/g, " ")
      .replace(/<\/text>/g, "\n")
      .replace(/<[^>]*>/g, "")
      .replace(/\s+/g, " ")
      .trim();
}

/**
 * @param {string} videoId YouTube video ID.
 * @return {Promise<{title: string, description: string, transcript: string}>}
 */
async function fetchYouTubeMetadataHtmlFallback(videoId) {
  try {
    const response = await axios.get(
        `https://www.youtube.com/watch?v=${videoId}`,
        {
          timeout: 15000,
          headers: {
            "User-Agent":
              "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
              "AppleWebKit/537.36 (KHTML, like Gecko) " +
              "Chrome/120.0.0.0 Safari/537.36",
            "Accept-Language":
              "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
          },
        },
    );

    const html = response.data;
    const playerResponse =
      extractJsonAfterMarker(html, "ytInitialPlayerResponse") || {};
    const details = playerResponse.videoDetails || {};

    let transcript = "";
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

    return {
      title: details.title || "",
      description: details.shortDescription || "",
      transcript,
    };
  } catch (error) {
    logger.warn("HTML fallback for YouTube metadata failed", {
      message: error.message,
    });

    return {
      title: "",
      description: "",
      transcript: "",
    };
  }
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
 * @return {Promise<{title: string, description: string, transcript: string}>}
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
        description: "",
        transcript: "",
      };

  if (!transcript && htmlData.transcript) {
    transcript = htmlData.transcript;
    logger.info(
        "Using HTML captionTrack fallback: " + transcript.length + " chars.",
    );
  }

  logger.info(
      "YouTube metadata result",
      {
        title: Boolean(htmlData.title),
        descriptionChars: htmlData.description.length,
        transcriptChars: transcript.length,
      },
  );

  return {
    title: htmlData.title || "",
    description: htmlData.description || "",
    transcript,
  };
}

/**
 * @param {*} value Value to search.
 * @return {string}
 */
function findDirectVideoUrl(value) {
  if (!value) return "";

  if (typeof value === "string") {
    const lower = value.toLowerCase();

    const looksVideo =
      lower.includes(".mp4") ||
      lower.includes("videoplayback") ||
      lower.includes("video") ||
      lower.includes("playaddr") ||
      lower.includes("download");

    const looksUrl =
      lower.startsWith("http://") ||
      lower.startsWith("https://");

    if (looksUrl && looksVideo) {
      return value;
    }

    return "";
  }

  if (Array.isArray(value)) {
    for (const item of value) {
      const found = findDirectVideoUrl(item);
      if (found) return found;
    }
    return "";
  }

  if (typeof value === "object") {
    const priorityKeys = [
      "videoUrl",
      "video_url",
      "downloadUrl",
      "download_url",
      "playAddr",
      "play_addr",
      "url",
      "src",
      "media",
    ];

    for (const key of priorityKeys) {
      if (Object.prototype.hasOwnProperty.call(value, key)) {
        const found = findDirectVideoUrl(value[key]);
        if (found) return found;
      }
    }

    for (const key of Object.keys(value)) {
      const found = findDirectVideoUrl(value[key]);
      if (found) return found;
    }
  }

  return "";
}

/**
 * Zero-key fallback extractor for TikTok, Instagram, Facebook, and X/Twitter.
 * Uses public oEmbed endpoints, TikWM public API, and social crawler OpenGraph
 * tags (facebookexternalhit / TelegramBot) that return full captions & streams.
 *
 * @param {string} url Target social/video URL.
 * @return {Promise<Object|null>}
 */
async function fetchZeroKeySocialMetadata(url) {
  const lower = String(url || "").toLowerCase();
  const result = {
    title: "",
    description: "",
    caption: "",
    author: "",
    thumbnailUrl: "",
    videoUrl: "",
  };

  if (lower.includes("tiktok.com")) {
    try {
      const oembedRes = await axios.get("https://www.tiktok.com/oembed", {
        params: {url},
        timeout: 10000,
      });
      if (oembedRes.data) {
        result.title = oembedRes.data.title || result.title;
        result.caption = oembedRes.data.title || result.caption;
        result.author = oembedRes.data.author_name || result.author;
        result.thumbnailUrl =
          oembedRes.data.thumbnail_url || result.thumbnailUrl;
      }
    } catch (err) {
      logger.warn("TikTok oEmbed fallback failed", {message: err.message});
    }

    try {
      const tikwmRes = await axios.get("https://www.tikwm.com/api/", {
        params: {url, hd: 0},
        timeout: 15000,
      });
      const data = tikwmRes.data && tikwmRes.data.data;
      if (data) {
        result.title = data.title || result.title;
        result.caption = data.title || result.caption;
        if (data.author) {
          result.author =
            data.author.nickname || data.author.unique_id || result.author;
        }
        result.thumbnailUrl =
          data.origin_cover || data.cover || result.thumbnailUrl;
        result.videoUrl = data.play || data.wmplay || result.videoUrl;
      }
    } catch (err) {
      logger.warn("TikWM metadata fallback failed", {message: err.message});
    }
  }

  const botAgents = [
    "facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)",
    "TelegramBot (like TwitterBot)",
  ];

  for (const ua of botAgents) {
    if (result.caption && result.videoUrl) break;
    try {
      const botRes = await axios.get(url, {
        timeout: 12000,
        maxRedirects: 5,
        headers: {
          "User-Agent": ua,
          "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
          "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
        },
      });
      if (typeof botRes.data === "string" && botRes.data.trim()) {
        const $ = cheerio.load(botRes.data);
        const ogTitle =
          $("meta[property=\"og:title\"]").attr("content") ||
          $("meta[name=\"twitter:title\"]").attr("content") ||
          $("title").text() ||
          "";
        const ogDesc =
          $("meta[property=\"og:description\"]").attr("content") ||
          $("meta[name=\"description\"]").attr("content") ||
          $("meta[name=\"twitter:description\"]").attr("content") ||
          "";
        const ogImage =
          $("meta[property=\"og:image\"]").attr("content") ||
          $("meta[name=\"twitter:image\"]").attr("content") ||
          "";
        const ogVideo =
          $("meta[property=\"og:video:secure_url\"]").attr("content") ||
          $("meta[property=\"og:video\"]").attr("content") ||
          $("meta[property=\"og:video:url\"]").attr("content") ||
          "";

        if (ogTitle && !result.title) {
          result.title = decodeHtmlEntities(ogTitle.trim());
        }
        if (ogDesc && ogDesc.length > result.description.length) {
          result.description = decodeHtmlEntities(ogDesc.trim());
        }
        if (ogImage && !result.thumbnailUrl) {
          result.thumbnailUrl = ogImage.trim();
        }
        if (ogVideo && !result.videoUrl && ogVideo.startsWith("http")) {
          result.videoUrl = ogVideo.trim();
        }
      }
    } catch (botErr) {
      logger.warn("Bot UA metadata fetch failed", {
        ua,
        message: botErr.message,
      });
    }
  }

  const hasAny =
    result.title ||
    result.description ||
    result.caption ||
    result.author ||
    result.thumbnailUrl ||
    result.videoUrl;

  return hasAny ? result : null;
}

/**
 * @param {string} url Target social/video URL.
 * @return {Promise<Object|null>}
 */
async function fetchProxyMetadata(url) {
  const zeroKeyData = await fetchZeroKeySocialMetadata(url);

  try {
    const rapidApiKey = process.env.RAPIDAPI_KEY || "";

    if (!rapidApiKey) {
      logger.info(
          "RAPIDAPI_KEY is not set; using zero-key social metadata extractor.",
      );
      return zeroKeyData;
    }

    logger.info("Triggering proxy metadata API fallback.");

    const response = await axios.get(
        "https://social-media-video-downloader.p.rapidapi.com/metadata",
        {
          params: {url},
          timeout: 20000,
          headers: {
            "X-RapidAPI-Key": rapidApiKey,
            "X-RapidAPI-Host":
              "social-media-video-downloader.p.rapidapi.com",
          },
        },
    );

    return Object.assign({}, zeroKeyData || {}, response.data || {});
  } catch (error) {
    logger.warn("Proxy metadata scraper failed", {
      message: error.message,
    });

    return zeroKeyData;
  }
}

/**
 * @param {string} url Direct video URL.
 * @param {string} tempVideoPath Temp file path.
 * @param {GoogleAIFileManager} fileManager Gemini file manager.
 * @return {Promise<Object>}
 */
async function uploadVideoForGemini(url, tempVideoPath, fileManager) {
  const response = await axios.get(url, {
    responseType: "stream",
    timeout: 180000,
    maxRedirects: 5,
    headers: {
      "User-Agent":
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
        "AppleWebKit/537.36 (KHTML, like Gecko) " +
        "Chrome/120.0.0.0 Safari/537.36",
      "Accept": "*/*",
    },
  });

  const writer = fs.createWriteStream(tempVideoPath);
  response.data.pipe(writer);

  await new Promise((resolve, reject) => {
    writer.on("finish", resolve);
    writer.on("error", reject);
    response.data.on("error", reject);
  });

  const uploadedFile = await fileManager.uploadFile(tempVideoPath, {
    mimeType: "video/mp4",
    displayName: "recipe_video",
  });

  let file = await fileManager.getFile(uploadedFile.file.name);

  while (file.state === "PROCESSING") {
    await new Promise((resolve) => setTimeout(resolve, 5000));
    file = await fileManager.getFile(uploadedFile.file.name);
  }

  if (file.state === "FAILED") {
    throw new Error("Gemini video file processing failed.");
  }

  return uploadedFile;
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
 * @param {string} url Any YouTube URL.
 * @return {string}
 */
function extractYouTubeVideoId(url) {
  try {
    const pattern =
      "(?:youtube\\.com\\/(?:watch\\?v=|embed\\/|v\\/|shorts\\/)" +
      "|youtu\\.be\\/)([^?&#\\s]+)";
    const match = url.match(new RegExp(pattern));
    return match ? match[1] : "";
  } catch (_) {
    return "";
  }
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isYouTubeUrl(url) {
  return (
    url.includes("youtube.com/shorts") ||
    url.includes("youtube.com/watch") ||
    url.includes("youtube.com/embed") ||
    url.includes("youtu.be")
  );
}

/**
 * @param {string} url URL.
 * @return {boolean}
 */
function isVideoSocialUrl(url) {
  const lower = String(url || "").toLowerCase();

  return (
    isYouTubeUrl(lower) ||
    lower.includes("tiktok.com") ||
    lower.includes("instagram.com") ||
    lower.includes("facebook.com") ||
    lower.includes("fb.watch") ||
    lower.includes("x.com") ||
    lower.includes("twitter.com")
  );
}

/**
 * @param {Object} proxyData Proxy metadata object.
 * @return {string}
 */
function proxyDataToEvidence(proxyData) {
  if (!proxyData) return "";

  const parts = [];

  const pushField = (label, value) => {
    if (value && typeof value === "string") {
      parts.push(`${label}: ${value}`);
    }
  };

  pushField("PROXY TITLE", proxyData.title);
  pushField("PROXY DESCRIPTION", proxyData.description);
  pushField("PROXY CAPTION", proxyData.caption);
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
function findRecipeJsonLd(jsonLdData) {
  if (!Array.isArray(jsonLdData)) return null;
  for (const item of jsonLdData) {
    if (!item) continue;
    const itemType = item["@type"];
    if (
      itemType === "Recipe" ||
      (Array.isArray(itemType) && itemType.includes("Recipe"))
    ) {
      return item;
    }
    if (Array.isArray(item["@graph"])) {
      const found = item["@graph"].find((x) => {
        if (!x) return false;
        const gType = x["@type"];
        return (
          gType === "Recipe" ||
          (Array.isArray(gType) && gType.includes("Recipe"))
        );
      });
      if (found) return found;
    }
  }
  return null;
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
 * @param {string} line Raw ingredient text.
 * @return {{name: string, quantity: number, unit: string, note: string, ingredientId: string}|null}
 */
function parseStructuredIngredientLine(line) {
  const trimmed = String(line || "").trim();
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
    let name = (match[3] || "").trim();
    if (!name) name = trimmed;

    let quantity = 1.0;
    if (qtyStr) {
      if (qtyStr.includes("/")) {
        const parts = qtyStr.split("/");
        const num = parseFloat(parts[0].trim());
        const denom = parseFloat(parts[1].trim());
        if (!isNaN(num) && !isNaN(denom) && denom > 0) {
          quantity = num / denom;
        }
      } else {
        const parsed = parseFloat(qtyStr.replace(",", "."));
        quantity = isNaN(parsed) ? 1.0 : parsed;
      }
    } else {
      quantity = 0.0;
    }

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
 * Parses Schema.org Recipe into Slera recipe schema.
 * @param {Object|null} recipeLd Recipe JSON-LD.
 * @param {string} url Source URL.
 * @param {string=} pageTitle Fallback title.
 * @param {Array<string>=} pageImages Candidate page images.
 * @return {Object|null}
 */
function parseSchemaOrgRecipe(recipeLd, url, pageTitle = "", pageImages = []) {
  if (!recipeLd) return null;

  const title =
    recipeLd.name || recipeLd.headline || pageTitle || "Imported Recipe";
  const description = recipeLd.description || "";

  let author = "";
  if (recipeLd.author) {
    if (typeof recipeLd.author === "string") {
      author = recipeLd.author;
    } else if (recipeLd.author.name) {
      author = String(recipeLd.author.name);
    } else if (Array.isArray(recipeLd.author) && recipeLd.author[0]) {
      author = recipeLd.author[0].name || String(recipeLd.author[0]);
    }
  }

  let mainImageUrl = "";
  const imageUrls = [];
  const rawImage = recipeLd.image;
  if (typeof rawImage === "string" && rawImage) {
    mainImageUrl = rawImage;
    imageUrls.push(rawImage);
  } else if (Array.isArray(rawImage) && rawImage.length > 0) {
    for (const img of rawImage) {
      const u = typeof img === "string" ? img : img && img.url;
      if (u) imageUrls.push(u);
    }
    mainImageUrl = imageUrls[0] || "";
  } else if (rawImage && rawImage.url) {
    mainImageUrl = rawImage.url;
    imageUrls.push(rawImage.url);
  }

  if (!mainImageUrl && Array.isArray(pageImages) && pageImages.length > 0) {
    mainImageUrl = pageImages[0];
    imageUrls.push(pageImages[0]);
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
  }

  const ingredients = [];
  if (Array.isArray(recipeLd.recipeIngredient)) {
    for (const raw of recipeLd.recipeIngredient) {
      const parsed = parseStructuredIngredientLine(raw);
      if (parsed) ingredients.push(parsed);
    }
  }

  const steps = [];
  const rawSteps = recipeLd.recipeInstructions;
  if (Array.isArray(rawSteps)) {
    for (const step of rawSteps) {
      if (typeof step === "string" && step.trim()) {
        steps.push({
          instruction: step.trim(),
          timers: extractTimersFromText(step),
          imageUrls: [],
          videoUrls: [],
          videoTimestamp: 0,
        });
      } else if (step && typeof step === "object") {
        if (
          step["@type"] === "HowToSection" &&
          Array.isArray(step.itemListElement)
        ) {
          for (const subStep of step.itemListElement) {
            const text = (subStep.text || subStep.name || "").trim();
            if (text) {
              const stepImages = [];
              if (typeof subStep.image === "string") {
                stepImages.push(subStep.image);
              } else if (Array.isArray(subStep.image)) {
                stepImages.push(...subStep.image);
              }
              steps.push({
                instruction: text,
                timers: extractTimersFromText(text),
                imageUrls: stepImages,
                videoUrls: [],
                videoTimestamp: 0,
              });
            }
          }
        } else {
          const text = (step.text || step.name || "").trim();
          if (text) {
            const stepImages = [];
            if (typeof step.image === "string") {
              stepImages.push(step.image);
            } else if (Array.isArray(step.image)) {
              for (const img of step.image) {
                if (typeof img === "string") stepImages.push(img);
                else if (img && img.url) stepImages.push(img.url);
              }
            } else if (step.image && step.image.url) {
              stepImages.push(step.image.url);
            }
            steps.push({
              instruction: text,
              timers: extractTimersFromText(text),
              imageUrls: stepImages,
              videoUrls: [],
              videoTimestamp: 0,
            });
          }
        }
      }
    }
  } else if (typeof rawSteps === "string" && rawSteps.trim()) {
    const lines = rawSteps.split(/\r?\n/).map((s) => s.trim()).filter(Boolean);
    for (const line of lines) {
      steps.push({
        instruction: line,
        timers: extractTimersFromText(line),
        imageUrls: [],
        videoUrls: [],
        videoTimestamp: 0,
      });
    }
  }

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
    tags.unshift(String(recipeLd.recipeCuisine));
  }

  return {
    needsMoreContent: false,
    title,
    sourceAuthor: author,
    description,
    mainImageUrl,
    imageUrls,
    servings,
    ingredients,
    steps,
    originalLanguage,
    tags,
    sourceUrl: url,
  };
}

/**
 * @param {string} url URL.
 * @return {Promise<Object>}
 */
async function scrapeStandardPageEvidence(url) {
  let directUrl = url;

  if (url.includes("reddit.com")) {
    directUrl = url.split("?")[0].replace(/\/$/, "") + ".json";
  }

  const response = await axios.get(directUrl, {
    timeout: 15000,
    headers: {
      "User-Agent":
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
        "AppleWebKit/537.36 (KHTML, like Gecko) " +
        "Chrome/120.0.0.0 Safari/537.36",
      "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
    },
  });

  let evidence = "";

  if (url.includes("reddit.com") && Array.isArray(response.data)) {
    const post = response.data[0] && response.data[0].data;
    const postChild = post && post.children && post.children[0];
    const postData = postChild ? postChild.data : null;

    const comments = response.data[1] && response.data[1].data;
    const commentsData = comments ? comments.children : null;

    if (postData) {
      evidence += `REDDIT TITLE: ${postData.title || ""}\n`;
      evidence += `POST BODY:\n${postData.selftext || ""}\n`;
    }

    if (commentsData && commentsData.length > 0) {
      evidence += "TOP COMMENTS:\n";

      for (let i = 0; i < Math.min(commentsData.length, 5); i++) {
        const body = commentsData[i].data && commentsData[i].data.body;
        evidence += `- ${body || ""}\n`;
      }
    }

    return {
      evidence,
      jsonLdData: [],
      pageTitle: postData ? postData.title || "" : "",
      images: [],
      recipeLd: null,
      schemaRecipe: null,
    };
  }

  const $ = cheerio.load(response.data);
  const pageTitle = $("title").text();
  const body = $("body").text().replace(/\s+/g, " ").trim();
  const bodyText = body.substring(0, 7000);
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

  if (bodyText) {
    evidence += `CONTENT EXCERPT:\n${bodyText}\n`;
  }

  if (jsonLdData.length > 0) {
    evidence += `JSON-LD METADATA:\n${JSON.stringify(jsonLdData, null, 2)}\n`;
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
    evidence += `META/OG IMAGES:\n${JSON.stringify(images)}\n`;
  }

  const recipeLd = findRecipeJsonLd(jsonLdData);
  const schemaRecipe = parseSchemaOrgRecipe(
      recipeLd,
      url,
      pageTitle,
      images,
  );

  return {
    evidence,
    jsonLdData,
    pageTitle,
    images,
    recipeLd,
    schemaRecipe,
  };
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

      const {url, sharedText} = req.body || {};

      if (!url) {
        return res.status(400).json({
          needsMoreContent: true,
          reason: "Missing URL.",
        });
      }

      const apiKey = geminiApiKey.value();

      if (!apiKey) {
        logger.error("Backend Error: GEMINI_API_KEY is missing");

        return res.status(500).json({
          needsMoreContent: true,
          reason: "Server configuration error.",
        });
      }

      const genAI = new GoogleGenerativeAI(apiKey);
      const fileManager = new GoogleAIFileManager(apiKey);

      logger.info(`Starting recipe ingestion pipeline for: ${url}`);

      const isYouTube = isYouTubeUrl(url);
      const videoId = isYouTube ? extractYouTubeVideoId(url) : "";
      const normalizedUrl =
        isYouTube && videoId ?
          `https://www.youtube.com/watch?v=${videoId}` :
          url;

      const tempVideoPath = path.join(os.tmpdir(), `vid_${Date.now()}.mp4`);

      let uploadedFile = null;
      let useNativeYouTubeUri = false;
      let scrapedStandard = null;
      let promptEvidence = `SOURCE URL: ${normalizedUrl}\n`;

      try {
        let hasReadableEvidence = false;
        let hasVideoEvidence = false;
        let proxyData = null;
        let resolvedDirectVideoUrl = "";

        if (sharedText && typeof sharedText === "string" && sharedText.trim()) {
          promptEvidence += `USER SHARED CAPTION:\n${sharedText.trim()}\n`;
          hasReadableEvidence = true;
        }

        if (isYouTube) {
          logger.info(
              "TIER 1 YouTube: transcript, HTML captionTracks, metadata",
          );

          if (videoId) {
            const ytData = await fetchYouTubeMetadataAndTranscript(videoId);

            if (ytData.title) {
              promptEvidence += `TITLE: ${ytData.title}\n`;
              hasReadableEvidence = true;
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

          try {
            const oEmbed = await fetchYouTubeOEmbed(normalizedUrl);

            if (oEmbed.title && !promptEvidence.includes("TITLE:")) {
              promptEvidence += `TITLE: ${oEmbed.title}\n`;
              hasReadableEvidence = true;
            }

            if (oEmbed.author_name) {
              promptEvidence += `AUTHOR: ${oEmbed.author_name}\n`;
              hasReadableEvidence = true;
            }

            if (oEmbed.thumbnail_url) {
              promptEvidence += `THUMBNAIL: ${oEmbed.thumbnail_url}\n`;
              hasReadableEvidence = true;
            }
          } catch (oEmbedError) {
            logger.warn("YouTube oEmbed failed", {
              message: oEmbedError.message,
            });
          }
        } else {
          logger.info("TIER 1 Direct HTML/JSON metadata extraction");

          try {
            scrapedStandard = await scrapeStandardPageEvidence(url);

            if (
              scrapedStandard &&
              scrapedStandard.evidence &&
              scrapedStandard.evidence.trim()
            ) {
              promptEvidence += scrapedStandard.evidence;
              hasReadableEvidence = true;
            }

            if (
              scrapedStandard &&
              scrapedStandard.schemaRecipe &&
              hasRecipeResult(scrapedStandard.schemaRecipe)
            ) {
              logger.info(
                  "Direct Schema.org recipe successfully parsed from page evidence.",
              );
              return res.status(200).json(scrapedStandard.schemaRecipe);
            }
          } catch (scrapeError) {
            logger.warn("Tier 1 scraping failed or blocked", {
              message: scrapeError.message,
            });
          }
        }

        const needsVisualFallback =
          isVideoSocialUrl(url) &&
          (
            !hasReadableEvidence ||
            !hasRecipeKeywords(promptEvidence) ||
            isYouTube
          );

        if (needsVisualFallback) {
          logger.info("TIER 2 Proxy metadata/video fallback triggered.");

          if (isYouTube && videoId) {
            useNativeYouTubeUri = true;
            hasVideoEvidence = true;
            logger.info(
                "Using native Gemini YouTube fileUri for direct video/audio inspection.",
            );
          }

          if (!hasVideoEvidence) {
            proxyData = await fetchProxyMetadata(url);

            if (proxyData) {
              const proxyEvidence = proxyDataToEvidence(proxyData);

              if (proxyEvidence.trim()) {
                promptEvidence += `\n${proxyEvidence}\n`;
                hasReadableEvidence = true;
              }

              const directVideoUrl = findDirectVideoUrl(proxyData);

              if (directVideoUrl) {
                resolvedDirectVideoUrl = directVideoUrl;
                try {
                  logger.info("Direct video URL found. Uploading to Gemini.");

                  uploadedFile = await uploadVideoForGemini(
                      directVideoUrl,
                      tempVideoPath,
                      fileManager,
                  );

                  hasVideoEvidence = true;

                  logger.info(
                      "Video uploaded to Gemini File API for visual/audio " +
                      "recipe extraction.",
                  );
                } catch (videoError) {
                  logger.warn("Video upload fallback failed", {
                    message: videoError.message,
                  });
                }
              } else {
                logger.warn("Proxy returned no direct video URL.");
              }
            }
          }
        }

        const hasKeywords = hasRecipeKeywords(promptEvidence);
        if (!hasVideoEvidence && (!hasReadableEvidence || !hasKeywords)) {
          if (
            scrapedStandard &&
            scrapedStandard.schemaRecipe &&
            hasRecipeResult(scrapedStandard.schemaRecipe)
          ) {
            return res.status(200).json(scrapedStandard.schemaRecipe);
          }
          logger.info(
              "Direct video unavailable and text evidence lacks recipe keywords. Rejecting to prevent hallucination.",
          );
          return res.status(200).json(
              needsMoreContent(
                  "Slera could not read enough recipe details from this link.",
              ),
          );
        }

        const content = [];

        if (uploadedFile) {
          content.push({
            fileData: {
              mimeType: uploadedFile.file.mimeType,
              fileUri: uploadedFile.file.uri,
            },
          });
        } else if (useNativeYouTubeUri) {
          content.push({
            fileData: {
              mimeType: "video/mp4",
              fileUri: normalizedUrl,
            },
          });
        }

        let finalPrompt =
          `${SYSTEM_PROMPT}\n\nEVIDENCE:\n${promptEvidence}`;

        if (uploadedFile || useNativeYouTubeUri) {
          finalPrompt +=
            "\n\nA video is attached. Inspect it for visible recipe " +
            "text, spoken instructions, ingredients, quantities, timers, " +
            "and cooking steps. Only use what is visible or audible.";
        }

        content.push({
          text: finalPrompt,
        });

        let result;
        const candidateModels = [
          MODEL_NAME,
          "gemini-2.5-flash",
          "gemini-2.0-flash",
        ];
        let lastModelError = null;

        for (const candidateModel of candidateModels) {
          try {
            const model = genAI.getGenerativeModel({
              model: candidateModel,
            });
            result = await model.generateContent(content);
            if (result) break;
          } catch (modelErr) {
            lastModelError = modelErr;
            logger.warn(
                `Model ${candidateModel} failed: ${modelErr.message}`,
            );
          }
        }

        if (!result && useNativeYouTubeUri && promptEvidence.trim()) {
          logger.info(
              "Native YouTube fileUri failed across models; trying text-only fallback.",
          );
          const fallbackContent = [{text: finalPrompt}];

          for (const candidateModel of candidateModels) {
            try {
              const model = genAI.getGenerativeModel({
                model: candidateModel,
              });
              result = await model.generateContent(fallbackContent);
              if (result) break;
            } catch (modelErr) {
              lastModelError = modelErr;
            }
          }
        }

        if (!result) {
          throw lastModelError ||
            new Error("All Gemini model candidates failed.");
        }

        const text = result.response.text();

        let recipeJson;

        try {
          recipeJson = JSON.parse(cleanGeminiJson(text));
        } catch (parseError) {
          logger.warn("Gemini JSON parse failed", {
            message: parseError.message,
            raw: text.substring(0, 500),
          });

          recipeJson = needsMoreContent();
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
            return res.status(200).json(scrapedStandard.schemaRecipe);
          }
          recipeJson = needsMoreContent();
        }

        if (recipeJson && recipeJson.needsMoreContent !== true) {
          if (!recipeJson.videoUrl) {
            if (isYouTube && normalizedUrl) {
              recipeJson.videoUrl = normalizedUrl;
            } else if (resolvedDirectVideoUrl) {
              recipeJson.videoUrl = resolvedDirectVideoUrl;
            }
          }
          recipeJson.steps = normalizeStepClips(recipeJson.steps);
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
          return res.status(200).json(scrapedStandard.schemaRecipe);
        }

        return res.status(200).json({
          needsMoreContent: true,
          reason: "Link currently unavailable for parsing.",
          details: error.message,
          jsonLd:
            scrapedStandard && scrapedStandard.recipeLd ?
              scrapedStandard.recipeLd :
              null,
          rawEvidence: promptEvidence || null,
        });
      } finally {
        if (uploadedFile) {
          await fileManager
              .deleteFile(uploadedFile.file.name)
              .catch((deleteError) => {
                logger.error("File deletion failed", {
                  message: deleteError.message,
                });
              });
        }

        try {
          if (tempVideoPath && fs.existsSync(tempVideoPath)) {
            fs.unlinkSync(tempVideoPath);
          }
        } catch (cleanupError) {
          logger.warn("Temp video unlinking failed", {
            message: cleanupError.message,
          });
        }
      }
    },
);

/**
 * Normalizes per-step clip bounds so end timestamps strictly follow starts.
 * When a step has a start timestamp without an explicit end timestamp, falls
 * back to the next step's start timestamp if strictly greater.
 *
 * @param {Array<Object>=} rawSteps Parsed steps array.
 * @return {Array<Object>}
 */
function normalizeStepClips(rawSteps) {
  if (!Array.isArray(rawSteps)) return [];

  const cleaned = rawSteps.map((step) => {
    if (!step || typeof step !== "object") return step;
    const rawStart = Number(step.videoTimestamp);
    const hasStart = Number.isFinite(rawStart) && rawStart >= 0;
    const start = hasStart ? Math.floor(rawStart) : null;
    const rawEnd = Number(step.videoEndTimestamp);
    const hasEnd =
      start !== null && Number.isFinite(rawEnd) && rawEnd > start;
    const end = hasEnd ? Math.floor(rawEnd) : null;
    return Object.assign({}, step, {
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
        nextStart > cur.videoTimestamp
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
  findRecipeJsonLd,
  parseStructuredIngredientLine,
  extractTimersFromText,
  parseSchemaOrgRecipe,
  scrapeStandardPageEvidence,
  isVideoSocialUrl,
  extractYouTubeVideoId,
  extractYoutubeTranscriptPackageText,
  normalizeStepClips,
};

