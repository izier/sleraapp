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
 * Resolves shortlinks and share redirects (TikTok, Instagram, Facebook, Reddit, X, Pinterest).
 *
 * @param {string} url Input URL.
 * @return {Promise<string>}
 */
async function resolveSocialRedirectUrl(url) {
  try {
    const res = await axios.get(url, {
      timeout: 8000,
      maxRedirects: 6,
      validateStatus: (s) => s >= 200 && s < 500,
      headers: {
        "User-Agent":
          "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) " +
          "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
      },
    });
    const finalUrl =
      res.request &&
      res.request.res &&
      res.request.res.responseUrl;
    if (finalUrl && typeof finalUrl === "string" && finalUrl.startsWith("http")) {
      return finalUrl;
    }
    if (typeof res.data === "string" && res.data.trim()) {
      const $ = cheerio.load(res.data);
      const canonical =
        $("meta[property=\"og:url\"]").attr("content") ||
        $("link[rel=\"canonical\"]").attr("href");
      if (canonical && canonical.startsWith("http")) {
        return decodeHtmlEntities(canonical.trim());
      }
    }
  } catch (_) {
    // Keep original URL on failure.
  }
  return url;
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
    lower.includes("log in or sign up to view") ||
    lower.includes("javascript is not available") ||
    lower === "instagram" ||
    lower === "facebook"
  );
}

/**
 * Parses Instagram `/p/{shortcode}/embed/captioned/` or OpenGraph HTML.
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

  const videoUrlMatch = searchableSource.match(
      /"video_url"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
  );
  if (videoUrlMatch && videoUrlMatch[1]) {
    const decodedVid = decodeJsonEscapedString(videoUrlMatch[1]);
    if (decodedVid.startsWith("http")) {
      out.videoUrl = decodedVid;
    }
  }

  if (!out.caption) {
    const capRegexes = [
      /"edge_media_to_caption"\s*:\s*\{\s*"edges"\s*:\s*\[\s*\{\s*"node"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
      /"caption"\s*:\s*\{\s*(?:[^{}]*,)?\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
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

  const displayUrlMatch = searchableSource.match(
      /"display_url"\s*:\s*"((?:[^"\\]|\\.)*)"/i,
  );
  if (displayUrlMatch && displayUrlMatch[1]) {
    const img = decodeJsonEscapedString(displayUrlMatch[1]);
    if (img.startsWith("http")) out.thumbnailUrl = img;
  }
  if (!out.thumbnailUrl) {
    const embImg = $("img.EmbeddedMediaImage").first().attr("src");
    if (embImg && embImg.startsWith("http")) {
      out.thumbnailUrl = decodeHtmlEntities(embImg);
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

  if (!out.videoUrl) {
    const ogVideo =
      $("meta[property=\"og:video:secure_url\"]").attr("content") ||
      $("meta[property=\"og:video\"]").attr("content") ||
      $("meta[property=\"og:video:url\"]").attr("content") ||
      "";
    if (ogVideo && ogVideo.startsWith("http")) {
      out.videoUrl = decodeHtmlEntities(ogVideo.trim());
    }
  }

  if (!out.thumbnailUrl) {
    const ogImg =
      $("meta[property=\"og:image\"]").attr("content") ||
      $("meta[name=\"twitter:image\"]").attr("content") ||
      "";
    if (ogImg && ogImg.startsWith("http")) {
      out.thumbnailUrl = decodeHtmlEntities(ogImg.trim());
    }
  }

  if (out.caption) {
    const firstLine = out.caption.split("\n")[0].trim();
    out.title = firstLine.length > 100 ? `${firstLine.substring(0, 100)}...` : firstLine;
  }

  return out;
}

/**
 * Parses FxTwitter, VxTwitter, or Twitter Syndication JSON payload.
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
  };
  if (!data || typeof data !== "object") return out;

  const tweet = data.tweet && typeof data.tweet === "object" ? data.tweet : data;

  let articleText = "";
  if (tweet.article && typeof tweet.article === "object") {
    const artTitle = tweet.article.title || "";
    const blocks =
      tweet.article.content && Array.isArray(tweet.article.content.blocks) ?
        tweet.article.content.blocks
            .map((b) => (b && b.text ? String(b.text).trim() : ""))
            .filter(Boolean)
            .join("\n") :
        tweet.article.preview_text || "";
    articleText = [artTitle, blocks].filter(Boolean).join("\n\n");
  }

  const noteTweetText =
    tweet.note_tweet &&
    tweet.note_tweet.note_tweet_results &&
    tweet.note_tweet.note_tweet_results.result &&
    tweet.note_tweet.note_tweet_results.result.text ?
      String(tweet.note_tweet.note_tweet_results.result.text) :
      "";

  const rawText =
    articleText ||
    noteTweetText ||
    (tweet.raw_text && tweet.raw_text.text) ||
    tweet.text ||
    tweet.full_text ||
    "";
  if (rawText) {
    out.caption = String(rawText).trim();
    out.description = out.caption;
    const firstLine = out.caption.split("\n")[0].trim();
    out.title = firstLine.length > 100 ? `${firstLine.substring(0, 100)}...` : firstLine;
  }

  const authorObj = tweet.author || tweet.user;
  if (authorObj && typeof authorObj === "object") {
    out.author = authorObj.name || authorObj.screen_name || "";
  }
  if (!out.author) {
    out.author = tweet.user_name || tweet.user_screen_name || "";
  }

  if (tweet.media && typeof tweet.media === "object") {
    if (Array.isArray(tweet.media.videos) && tweet.media.videos.length > 0) {
      const v = tweet.media.videos[0];
      if (v && v.url) out.videoUrl = String(v.url).trim();
      if (v && v.thumbnail_url) out.thumbnailUrl = String(v.thumbnail_url).trim();
    }
    if (!out.thumbnailUrl && Array.isArray(tweet.media.photos) && tweet.media.photos.length > 0) {
      const p = tweet.media.photos[0];
      if (p && p.url) out.thumbnailUrl = String(p.url).trim();
    }
  }

  if (Array.isArray(tweet.media_extended)) {
    for (const m of tweet.media_extended) {
      if (!m || typeof m !== "object") continue;
      if ((m.type === "video" || m.type === "gif") && m.url && !out.videoUrl) {
        out.videoUrl = String(m.url).trim();
      }
      if (m.thumbnail_url && !out.thumbnailUrl) {
        out.thumbnailUrl = String(m.thumbnail_url).trim();
      } else if (m.url && !out.thumbnailUrl && m.type === "image") {
        out.thumbnailUrl = String(m.url).trim();
      }
    }
  }

  const pickBestVariant = (variants) => {
    if (!Array.isArray(variants)) return "";
    let bestUrl = "";
    let bestBitrate = -1;
    for (const v of variants) {
      if (!v || typeof v !== "object") continue;
      const cType = String(v.content_type || v.type || "").toLowerCase();
      const vUrl = String(v.url || v.src || "").trim();
      if (!vUrl) continue;
      if (cType.includes("mp4") || vUrl.includes(".mp4")) {
        const br = Number(v.bitrate) || 0;
        if (br >= bestBitrate) {
          bestBitrate = br;
          bestUrl = vUrl;
        }
      }
    }
    return bestUrl;
  };

  if (!out.videoUrl && tweet.video && Array.isArray(tweet.video.variants)) {
    out.videoUrl = pickBestVariant(tweet.video.variants);
    if (!out.thumbnailUrl && tweet.video.poster) {
      out.thumbnailUrl = String(tweet.video.poster).trim();
    }
  }

  if (!out.videoUrl && Array.isArray(tweet.mediaDetails)) {
    for (const md of tweet.mediaDetails) {
      if (!md || typeof md !== "object") continue;
      if (!out.thumbnailUrl && md.media_url_https) {
        out.thumbnailUrl = String(md.media_url_https).trim();
      }
      if (!out.videoUrl && md.video_info && Array.isArray(md.video_info.variants)) {
        out.videoUrl = pickBestVariant(md.video_info.variants);
      }
    }
  }

  return out;
}

/**
 * Parses Facebook HTML (OpenGraph + embedded Relay JSON for Reels/Watch/Videos).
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
    out.videoUrl = decodeHtmlEntities(ogVideo.trim());
  }

  if (!out.videoUrl) {
    const streamKeys = [
      "browser_native_hd_url",
      "playable_url_quality_hd",
      "browser_native_sd_url",
      "playable_url",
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
          out.videoUrl = candidate;
          break;
        }
      }
    }
  }

  let relayText = "";
  for (const regex of [
    /"message"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"/i,
    /"description"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"/i,
  ]) {
    const m = html.match(regex);
    if (m && m[1]) {
      const decoded = decodeJsonEscapedString(m[1]).trim();
      if (decoded.length > relayText.length) {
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
  const decodedOgDesc = ogDesc ? decodeHtmlEntities(ogDesc.trim()) : "";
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
  const isGenericFbTitle = /^(facebook|log in or sign up to view|watch|reel)$/i.test(
      decodedTitle,
  );
  if (!isGenericFbTitle && decodedTitle) {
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
 * Parses Reddit `.json` listing array (post + comments + crosspost + reddit_video).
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

  const extractRedditVideo = (node) => {
    if (!node || typeof node !== "object") return "";
    const candidates = [
      node.secure_media && node.secure_media.reddit_video,
      node.media && node.media.reddit_video,
      node.preview && node.preview.reddit_video_preview,
    ];
    for (const rv of candidates) {
      if (rv && typeof rv === "object") {
        if (rv.fallback_url) return decodeHtmlEntities(String(rv.fallback_url).trim());
        if (rv.scrubber_media_url) {
          return decodeHtmlEntities(String(rv.scrubber_media_url).trim());
        }
      }
    }
    if (
      node.url_overridden_by_dest &&
      String(node.url_overridden_by_dest).endsWith(".mp4")
    ) {
      return decodeHtmlEntities(String(node.url_overridden_by_dest).trim());
    }
    return "";
  };

  const videoUrl =
    extractRedditVideo(postData) || extractRedditVideo(crosspostParent);

  const images = [];
  const collectImages = (node) => {
    if (!node || typeof node !== "object") return;
    if (node.preview && Array.isArray(node.preview.images)) {
      for (const img of node.preview.images) {
        if (img && img.source && img.source.url) {
          images.push(decodeHtmlEntities(String(img.source.url)));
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
    if (node.thumbnail && String(node.thumbnail).startsWith("http")) {
      images.push(decodeHtmlEntities(String(node.thumbnail)));
    }
  };
  collectImages(postData);
  collectImages(crosspostParent);

  const comments = [];
  const visitComments = (children, depth = 0) => {
    if (depth > 3 || !Array.isArray(children)) return;
    for (const child of children) {
      const cData = child && child.data;
      if (!cData || typeof cData !== "object") continue;
      const cAuthor = String(cData.author || "");
      const body = String(cData.body || "").trim();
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
    videoUrl,
    thumbnailUrl: images[0] || "",
    images,
    evidence,
  };
}

/**
 * Zero-key fallback extractor for TikTok, Instagram, Facebook, X/Twitter, Reddit, and other video sources.
 * Uses public oEmbed endpoints, TikWM public API, Instagram captioned embed,
 * FxTwitter/VxTwitter/Syndication, Reddit JSON, and social crawler OpenGraph tags.
 *
 * @param {string} url Target social/video URL.
 * @return {Promise<Object|null>}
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
    lowerInitial.includes("dai.ly")
  ) {
    targetUrl = await resolveSocialRedirectUrl(targetUrl);
  }

  const lower = targetUrl.toLowerCase();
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
        params: {url: targetUrl},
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
        params: {url: targetUrl, hd: 0},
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
        const playUrl = data.play || data.wmplay || "";
        if (playUrl) {
          result.videoUrl = playUrl.startsWith("http") ?
            playUrl :
            `https://www.tikwm.com${playUrl}`;
        }
      }
    } catch (err) {
      logger.warn("TikWM metadata fallback failed", {message: err.message});
    }

    if (!result.caption) {
      try {
        const jinaRes = await axios.get(`https://r.jina.ai/${targetUrl}`, {
          timeout: 10000,
        });
        if (
          typeof jinaRes.data === "string" &&
          jinaRes.data.trim() &&
          !isSocialLoginBoilerplate(jinaRes.data)
        ) {
          result.caption = jinaRes.data.trim();
          result.description = result.caption;
        }
      } catch (_) {
        // Ignore Jina fallback failure.
      }
    }
  } else if (lower.includes("instagram.com") || lower.includes("instagr.am")) {
    const igMatch = targetUrl.match(
        /(?:instagram\.com|instagr\.am)\/(?:[\w.-]+\/)?(?:reel|reels|p|tv)\/([A-Za-z0-9_-]+)/i,
    );
    const shortcode = igMatch ? igMatch[1] : "";
    if (shortcode) {
      const igCandidates = [
        `https://www.instagram.com/p/${shortcode}/embed/captioned/`,
        `https://www.instagram.com/reel/${shortcode}/embed/captioned/`,
        `https://www.ddinstagram.com/reels/${shortcode}`,
        `https://www.kkinstagram.com/reel/${shortcode}`,
      ];
      for (const igEndpoint of igCandidates) {
        if (result.caption && result.videoUrl) break;
        try {
          const embedRes = await axios.get(igEndpoint, {
            timeout: 10000,
            headers: {
              "User-Agent":
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
                "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
              "Accept-Language": "en-US,en;q=0.9,id;q=0.8",
            },
          });
          if (typeof embedRes.data === "string") {
            const parsedIg = parseInstagramEmbedHtml(embedRes.data);
            result.title = result.title || parsedIg.title;
            if (parsedIg.caption && parsedIg.caption.length > result.caption.length) {
              result.caption = parsedIg.caption;
              result.description = parsedIg.description;
            }
            result.author = result.author || parsedIg.author;
            result.thumbnailUrl = result.thumbnailUrl || parsedIg.thumbnailUrl;
            result.videoUrl = result.videoUrl || parsedIg.videoUrl;
          }
        } catch (err) {
          logger.warn("Instagram candidate fetch failed", {
            endpoint: igEndpoint,
            message: err.message,
          });
        }
      }
      if (!result.videoUrl || !result.caption) {
        try {
          const gqlUrl =
            "https://www.instagram.com/graphql/query/?doc_id=8845758582119845&variables=" +
            encodeURIComponent(JSON.stringify({shortcode}));
          const gqlRes = await axios.get(gqlUrl, {
            timeout: 10000,
            headers: {
              "User-Agent":
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
                "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
              "X-IG-App-ID": "936619743392459",
              "Accept": "application/json",
            },
          });
          const media =
            gqlRes.data &&
            gqlRes.data.data &&
            (gqlRes.data.data.xdt_shortcode_media ||
              gqlRes.data.data.shortcode_media);
          if (media && typeof media === "object") {
            if (!result.videoUrl && media.video_url) {
              result.videoUrl = String(media.video_url).trim();
            }
            if (!result.thumbnailUrl && media.display_url) {
              result.thumbnailUrl = String(media.display_url).trim();
            }
            if (!result.author && media.owner && media.owner.username) {
              result.author = String(media.owner.username).trim();
            }
            const edges =
              media.edge_media_to_caption && media.edge_media_to_caption.edges;
            if (
              !result.caption &&
              Array.isArray(edges) &&
              edges[0] &&
              edges[0].node &&
              edges[0].node.text
            ) {
              const gqlCap = String(edges[0].node.text).trim();
              if (!isSocialLoginBoilerplate(gqlCap)) {
                result.caption = gqlCap;
                result.description = gqlCap;
              }
            }
          }
        } catch (_) {
          // Ignore GraphQL fallback error.
        }
      }
      if (!result.caption) {
        for (const jinaTarget of [
          `https://r.jina.ai/https://www.instagram.com/p/${shortcode}/embed/captioned/`,
          `https://r.jina.ai/https://www.instagram.com/reel/${shortcode}/`,
        ]) {
          try {
            const jinaRes = await axios.get(jinaTarget, {timeout: 10000});
            if (
              typeof jinaRes.data === "string" &&
              jinaRes.data.trim() &&
              !isSocialLoginBoilerplate(jinaRes.data)
            ) {
              result.caption = jinaRes.data.trim();
              result.description = result.caption;
              break;
            }
          } catch (_) {
            // Ignore Jina fallback failure.
          }
        }
      }
    }
  } else if (
    lower.includes("x.com") ||
    lower.includes("twitter.com") ||
    lower.includes("fxtwitter.com") ||
    lower.includes("vxtwitter.com") ||
    lower.includes("fixupx.com")
  ) {
    const tweetMatch = targetUrl.match(
        /(?:status|statuses)\/(\d+)/i,
    );
    const tweetId = tweetMatch ? tweetMatch[1] : "";
    if (tweetId) {
      const endpoints = [
        `https://api.fxtwitter.com/status/${tweetId}`,
        `https://api.vxtwitter.com/Twitter/status/${tweetId}`,
        `https://cdn.syndication.twimg.com/tweet-result?id=${tweetId}&token=a`,
      ];
      for (const ep of endpoints) {
        if (result.caption && result.videoUrl) break;
        try {
          const xRes = await axios.get(ep, {timeout: 10000});
          if (xRes.data && typeof xRes.data === "object") {
            const parsedX = parseTwitterApiPayload(xRes.data);
            result.title = parsedX.title || result.title;
            result.caption = parsedX.caption || result.caption;
            result.description = parsedX.description || result.description;
            result.author = parsedX.author || result.author;
            result.thumbnailUrl = parsedX.thumbnailUrl || result.thumbnailUrl;
            result.videoUrl = parsedX.videoUrl || result.videoUrl;
          }
        } catch (err) {
          logger.warn("X/Twitter zero-key API fallback failed", {
            endpoint: ep,
            message: err.message,
          });
        }
      }
    }
  } else if (lower.includes("reddit.com") || lower.includes("redd.it")) {
    try {
      const cleanUrl = targetUrl.split("?")[0].replace(/\/$/, "");
      const jsonUrl = cleanUrl.endsWith(".json") ?
        `${cleanUrl}?raw_json=1` :
        `${cleanUrl}.json?raw_json=1`;
      const redditRes = await axios.get(jsonUrl, {
        timeout: 12000,
        headers: {
          "User-Agent": "Mozilla/5.0 (compatible; SleraRecipeBot/1.0)",
          "Accept": "application/json",
        },
      });
      const parsedReddit = parseRedditListingJson(redditRes.data);
      if (parsedReddit) {
        result.title = parsedReddit.title || result.title;
        result.caption = parsedReddit.caption || result.caption;
        result.description = parsedReddit.description || result.description;
        result.author = parsedReddit.author || result.author;
        result.thumbnailUrl = parsedReddit.thumbnailUrl || result.thumbnailUrl;
        result.videoUrl = parsedReddit.videoUrl || result.videoUrl;
      }
    } catch (err) {
      logger.warn("Reddit JSON metadata fetch failed", {message: err.message});
    }
  } else if (
    lower.includes("facebook.com") ||
    lower.includes("fb.watch") ||
    lower.includes("fb.me")
  ) {
    const fbAgents = [
      "facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)",
      "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
    ];
    for (const ua of fbAgents) {
      if (result.caption && result.videoUrl) break;
      try {
        const fbRes = await axios.get(targetUrl, {
          timeout: 12000,
          maxRedirects: 5,
          headers: {
            "User-Agent": ua,
            "Accept":
              "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
            "Accept-Language": "en-US,en;q=0.9,id;q=0.8",
          },
        });
        if (typeof fbRes.data === "string" && fbRes.data.trim()) {
          const parsedFb = parseFacebookHtml(fbRes.data);
          result.title = parsedFb.title || result.title;
          if (parsedFb.caption && parsedFb.caption.length > result.caption.length) {
            result.caption = parsedFb.caption;
            result.description = parsedFb.description;
          }
          result.author = parsedFb.author || result.author;
          result.thumbnailUrl = parsedFb.thumbnailUrl || result.thumbnailUrl;
          result.videoUrl = parsedFb.videoUrl || result.videoUrl;
        }
      } catch (err) {
        logger.warn("Facebook HTML fetch failed", {message: err.message});
      }
    }
    if (!result.caption) {
      try {
        const jinaRes = await axios.get(`https://r.jina.ai/${targetUrl}`, {
          timeout: 10000,
        });
        if (
          typeof jinaRes.data === "string" &&
          jinaRes.data.trim() &&
          !isSocialLoginBoilerplate(jinaRes.data)
        ) {
          result.caption = jinaRes.data.trim();
          result.description = result.caption;
        }
      } catch (_) {
        // Ignore Jina fallback failure.
      }
    }
  }

  const botAgents = [
    "facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)",
    "TelegramBot (like TwitterBot)",
  ];

  for (const ua of botAgents) {
    if (result.caption && result.videoUrl) break;
    try {
      const botRes = await axios.get(targetUrl, {
        timeout: 12000,
        maxRedirects: 5,
        headers: {
          "User-Agent": ua,
          "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
          "Accept-Language": "id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7",
        },
      });
      if (typeof botRes.data === "string" && botRes.data.trim()) {
        if (lower.includes("instagram.com") || lower.includes("instagr.am")) {
          const parsedIg = parseInstagramEmbedHtml(botRes.data);
          result.title = result.title || parsedIg.title;
          if (parsedIg.caption && parsedIg.caption.length > result.caption.length) {
            result.caption = parsedIg.caption;
            result.description = parsedIg.description;
          }
          result.author = result.author || parsedIg.author;
          result.thumbnailUrl = result.thumbnailUrl || parsedIg.thumbnailUrl;
          result.videoUrl = result.videoUrl || parsedIg.videoUrl;
          continue;
        }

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
          $("meta[name=\"twitter:player:stream\"]").attr("content") ||
          "";

        if (ogTitle && !result.title) {
          result.title = decodeHtmlEntities(ogTitle.trim());
        }
        if (ogDesc && ogDesc.length > result.description.length) {
          result.description = decodeHtmlEntities(ogDesc.trim());
          if (!result.caption) result.caption = result.description;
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
    lower.includes("instagr.am") ||
    lower.includes("facebook.com") ||
    lower.includes("fb.watch") ||
    lower.includes("fb.me") ||
    lower.includes("x.com") ||
    lower.includes("twitter.com") ||
    lower.includes("t.co/") ||
    lower.includes("fxtwitter.com") ||
    lower.includes("vxtwitter.com") ||
    lower.includes("fixupx.com") ||
    lower.includes("reddit.com") ||
    lower.includes("redd.it") ||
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
    lower.includes("likee.video")
  );
}

/**
 * Returns true only when `url` is a YouTube link or a direct playable media
 * stream (e.g. `.mp4`, `.m3u8`, `.webm`, or known media stream CDNs), rather
 * than a social post HTML webpage URL.
 *
 * @param {string} url Candidate video URL.
 * @return {boolean}
 */
function isPlayableVideoStreamUrl(url) {
  const trimmed = String(url || "").trim();
  if (!trimmed || !/^https?:\/\//i.test(trimmed)) return false;
  if (isYouTubeUrl(trimmed.toLowerCase())) return true;
  const lower = trimmed.toLowerCase();
  if (
    /\.(mp4|m3u8|webm|mov|m4v|mpd)(\?|#|$)/i.test(lower) ||
    lower.includes("video.twimg.com") ||
    lower.includes("googlevideo.com") ||
    lower.includes("tiktokcdn") ||
    lower.includes("tikwm.com") ||
    lower.includes("cdninstagram.com") ||
    lower.includes("fbcdn.net") ||
    lower.includes("xhscdn.com") ||
    lower.includes("pinimg.com/videos/") ||
    (lower.includes("v.redd.it") &&
      (lower.includes("dash_") ||
        lower.includes("cmaf_") ||
        lower.includes("hls")))
  ) {
    return true;
  }
  return false;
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
  let targetUrl = url;
  if (
    url.includes("redd.it") ||
    url.includes("/s/") ||
    (url.includes("reddit.com") && !url.includes("/comments/"))
  ) {
    targetUrl = await resolveSocialRedirectUrl(url);
  }

  let directUrl = targetUrl;

  if (directUrl.includes("reddit.com")) {
    directUrl = directUrl.split("?")[0].replace(/\/$/, "") + ".json?raw_json=1";
  }

  let responseData = null;
  try {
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
    responseData = response.data;
  } catch (err) {
    logger.warn("Direct standard page fetch failed, trying reader fallback", {
      url: directUrl,
      message: err.message,
    });
  }

  let evidence = "";

  if (directUrl.includes("reddit.com") && Array.isArray(responseData)) {
    const parsedReddit = parseRedditListingJson(responseData);
    if (parsedReddit) {
      return {
        evidence: parsedReddit.evidence,
        jsonLdData: [],
        pageTitle: parsedReddit.title,
        images: parsedReddit.images || [],
        directVideoUrl: parsedReddit.videoUrl || "",
        author: parsedReddit.author || "",
        recipeLd: null,
        schemaRecipe: null,
      };
    }
  }

  if (typeof responseData === "string" && responseData.trim()) {
    const $ = cheerio.load(responseData);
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

    let recipeLd = findRecipeJsonLd(jsonLdData);
    if (!recipeLd) {
      const microIngredients = [];
      $("[itemprop=\"recipeIngredient\"], [itemprop=\"ingredients\"]").each((_, el) => {
        const txt = $(el).text().replace(/\s+/g, " ").trim();
        if (txt) microIngredients.push(txt);
      });
      const microSteps = [];
      $("[itemprop=\"recipeInstructions\"]").each((_, el) => {
        const txt = $(el).text().replace(/\s+/g, " ").trim();
        if (txt) microSteps.push(txt);
      });
      if (microIngredients.length > 0 && microSteps.length > 0) {
        recipeLd = {
          "@type": "Recipe",
          "name": $("[itemprop=\"name\"]").first().text().trim() || pageTitle,
          "author": $("[itemprop=\"author\"]").first().text().trim() || "",
          "recipeIngredient": microIngredients,
          "recipeInstructions": microSteps,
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
      evidence += `META/OG IMAGES:\n${JSON.stringify(images)}\n`;
    }

    const schemaRecipe = parseSchemaOrgRecipe(
        recipeLd,
        url,
        pageTitle,
        images,
    );

    if (!schemaRecipe && bodyText.length < 300) {
      try {
        const jinaRes = await axios.get(`https://r.jina.ai/${targetUrl}`, {
          timeout: 12000,
        });
        if (typeof jinaRes.data === "string" && jinaRes.data.trim().length > bodyText.length) {
          evidence += `\nREADER EXCERPT:\n${jinaRes.data.trim().substring(0, 12000)}\n`;
        }
      } catch (_) {
        // Ignore Jina fallback failure.
      }
    }

    return {
      evidence,
      jsonLdData,
      pageTitle,
      images,
      recipeLd,
      schemaRecipe,
    };
  }

  try {
    const jinaRes = await axios.get(`https://r.jina.ai/${targetUrl}`, {
      timeout: 15000,
    });
    if (typeof jinaRes.data === "string" && jinaRes.data.trim()) {
      const jinaText = jinaRes.data.trim().substring(0, 12000);
      return {
        evidence: `READER EXCERPT:\n${jinaText}\n`,
        jsonLdData: [],
        pageTitle: "",
        images: [],
        recipeLd: null,
        schemaRecipe: null,
      };
    }
  } catch (_) {
    // Ignore Jina fallback failure.
  }

  return {
    evidence: "",
    jsonLdData: [],
    pageTitle: "",
    images: [],
    recipeLd: null,
    schemaRecipe: null,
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
            if (scrapedStandard && scrapedStandard.directVideoUrl) {
              resolvedDirectVideoUrl = scrapedStandard.directVideoUrl;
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

              const directVideoUrl =
                findDirectVideoUrl(proxyData) || resolvedDirectVideoUrl;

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
            } else if (resolvedDirectVideoUrl) {
              try {
                uploadedFile = await uploadVideoForGemini(
                    resolvedDirectVideoUrl,
                    tempVideoPath,
                    fileManager,
                );
                hasVideoEvidence = true;
              } catch (videoError) {
                logger.warn("Direct video upload failed", {
                  message: videoError.message,
                });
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
          if (isYouTube && normalizedUrl) {
            recipeJson.videoUrl = normalizedUrl;
          } else if (resolvedDirectVideoUrl) {
            recipeJson.videoUrl = resolvedDirectVideoUrl;
          } else if (
            recipeJson.videoUrl &&
            !isPlayableVideoStreamUrl(recipeJson.videoUrl)
          ) {
            recipeJson.videoUrl = null;
          }
          if (!recipeJson.sourceAuthor) {
            recipeJson.sourceAuthor =
              (proxyData && (proxyData.author || proxyData.author_name)) ||
              (scrapedStandard && scrapedStandard.author) ||
              null;
          }
          const fallbackThumb =
            (proxyData && (proxyData.thumbnailUrl || proxyData.thumbnail_url)) ||
            (scrapedStandard &&
              Array.isArray(scrapedStandard.images) &&
              scrapedStandard.images[0]) ||
            null;
          if (!recipeJson.mainImageUrl && fallbackThumb) {
            recipeJson.mainImageUrl = fallbackThumb;
          }
          if (!recipeJson.thumbnailUrl && fallbackThumb) {
            recipeJson.thumbnailUrl = fallbackThumb;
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
  isPlayableVideoStreamUrl,
  parseInstagramEmbedHtml,
  parseTwitterApiPayload,
  parseFacebookHtml,
  parseRedditListingJson,
  extractYouTubeVideoId,
  extractYoutubeTranscriptPackageText,
  normalizeStepClips,
};

