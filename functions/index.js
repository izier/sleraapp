const {onRequest} = require("firebase-functions/v2/https");
const {
  onDocumentCreated,
  onDocumentDeleted,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");
const {
  getFirestore,
  FieldPath,
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");
const {getAuth} = require("firebase-admin/auth");
const {initializeApp} = require("firebase-admin/app");
const logger = require("firebase-functions/logger");
const {defineSecret} = require("firebase-functions/params");

const {GoogleGenerativeAI} = require("@google/generative-ai");
const {GoogleAIFileManager} = require("@google/generative-ai/server");

const axios = require("axios");
const cheerio = require("cheerio");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const os = require("os");

const {YoutubeTranscript} = require("youtube-transcript");
const ytdl = require("@distube/ytdl-core");
const {
  dayId: priceDayId,
  moderatePriceContribution,
  nextPriceAggregate,
  normalizePriceContribution,
} = require("./price_intelligence");

const geminiApiKey = defineSecret("GEMINI_API_KEY");

initializeApp();
const db = getFirestore();

const MODEL_NAME = "gemini-2.5-flash";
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
8. TIMESTAMPS & STEP MEDIA: For video sources, populate the step's "videoTimestamp" with the start time of the step in seconds (integer) whenever the evidence supports it. Do not invent timestamps. If the evidence provides step-specific video URLs or step-specific image URLs, extract them strictly into their respective step's "videoUrls" or "imageUrls" array.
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
      "videoTimestamp": 0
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
    const parts = [];

    for (const event of data.events) {
      if (!Array.isArray(event.segs)) continue;

      for (const seg of event.segs) {
        if (seg && seg.utf8) {
          parts.push(seg.utf8);
        }
      }
    }

    return parts
        .join(" ")
        .replace(/\s+/g, " ")
        .trim();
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

  return result.value
      .map((item) => item.text || "")
      .filter(Boolean)
      .join(" ")
      .replace(/\s+/g, " ")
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
 * @param {string} url Target social/video URL.
 * @return {Promise<Object|null>}
 */
async function fetchProxyMetadata(url) {
  try {
    const rapidApiKey = process.env.RAPIDAPI_KEY || "";

    if (!rapidApiKey) {
      logger.warn("RAPIDAPI_KEY is not set. Skipping proxy fallback.");
      return null;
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

    return response.data;
  } catch (error) {
    logger.warn("Proxy metadata scraper failed", {
      message: error.message,
    });

    return null;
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
 * @param {string} videoId YouTube video ID.
 * @param {string} tempVideoPath Temp file path.
 * @return {Promise<void>}
 */
async function downloadYouTubeVideoDirectly(videoId, tempVideoPath) {
  const stream = ytdl(`https://www.youtube.com/watch?v=${videoId}`, {
    quality: "lowest",
    filter: "audioandvideo",
  });

  const writer = fs.createWriteStream(tempVideoPath);
  stream.pipe(writer);

  await new Promise((resolve, reject) => {
    writer.on("finish", resolve);
    writer.on("error", reject);
    stream.on("error", reject);
  });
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
  const lower = url.toLowerCase();

  return (
    isYouTubeUrl(lower) ||
    lower.includes("tiktok.com") ||
    lower.includes("instagram.com") ||
    lower.includes("facebook.com/reel") ||
    lower.includes("fb.watch")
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

  return parts.join("\n");
}

/**
 * @param {string} url URL.
 * @return {Promise<string>}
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

    return evidence;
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

  return evidence;
}

exports.scrapevideometadata = onRequest(
    {
      cors: true,
      timeoutSeconds: 540,
      memory: "2GiB",
      region: "asia-southeast2",
      secrets: [geminiApiKey],
    },
    async (req, res) => {
      const {url} = req.body || {};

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

      try {
        let promptEvidence = `SOURCE URL: ${normalizedUrl}\n`;
        let hasReadableEvidence = false;
        let hasVideoEvidence = false;
        let proxyData = null;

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
            const pageEvidence = await scrapeStandardPageEvidence(url);

            if (pageEvidence.trim()) {
              promptEvidence += pageEvidence;
              hasReadableEvidence = true;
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
            try {
              logger.info("Direct YouTube video download triggered.");
              await downloadYouTubeVideoDirectly(videoId, tempVideoPath);
              uploadedFile = await fileManager.uploadFile(tempVideoPath, {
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

              hasVideoEvidence = true;
              logger.info(
                  "YouTube video downloaded and uploaded successfully to Gemini File API.",
              );
            } catch (ytdlError) {
              logger.warn("Direct YouTube video download/upload failed", {
                message: ytdlError.message,
              });
            }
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
          logger.info("Direct video unavailable and text evidence lacks recipe keywords. Rejecting to prevent hallucination.");
          return res.status(200).json(
              needsMoreContent(
                  "Slera could not read enough recipe details from this link.",
              ),
          );
        }

        const model = genAI.getGenerativeModel({
          model: MODEL_NAME,
        });

        const content = [];

        if (uploadedFile) {
          content.push({
            fileData: {
              mimeType: uploadedFile.file.mimeType,
              fileUri: uploadedFile.file.uri,
            },
          });
        }

        const sanitizedEvidence = promptEvidence
            .replace(/New York Times/gi, "Classic Cooking")
            .replace(/NYT/gi, "Classic Cooking")
            .replace(/nytimes\.com/gi, "cooking.com");

        let finalPrompt =
          `${SYSTEM_PROMPT}\n\nEVIDENCE:\n${sanitizedEvidence}`;

        if (uploadedFile) {
          finalPrompt +=
            "\n\nA video file is attached. Inspect it for visible recipe " +
            "text, spoken instructions, ingredients, quantities, timers, " +
            "and cooking steps. Only use what is visible or audible.";
        }

        content.push({
          text: finalPrompt,
        });

        const result = await model.generateContent(content);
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
          recipeJson = needsMoreContent();
        }

        return res.status(200).json(recipeJson);
      } catch (error) {
        logger.error(`Scrape failed for URL: ${url}`, {
          message: error.message,
          stack: error.stack,
        });

        return res.status(200).json({
          needsMoreContent: true,
          reason: "Link currently unavailable for parsing.",
          details: error.message,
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

        if (fs.existsSync(tempVideoPath)) {
          fs.unlinkSync(tempVideoPath);
        }
      }
    },
);

/**
 * SOCIAL COUNTERS & NOTIFICATIONS
 */

const NOTIFICATION_TYPE = {
  SYSTEM: "system",
  SOCIAL: "social",
  CHAT: "chat",
};

const USERNAME_LOOKUP_REGION = "asia-southeast2";
const AI_CREDIT_REGION = "asia-southeast2";
const HOUSEHOLD_REGION = "asia-southeast2";
const RECIPE_IMPORT_REGION = "asia-southeast2";
const VARIATION_REGION = "asia-southeast2";
const SOURCE_IMPORT_AUTHOR_ID = "external_source";
const SLERA_VARIATION_AUTHOR_ID = "slera_ai";

const AI_TIERS = {
  free: {
    monthlyCredits: 10,
    dailyGuardrail: 3,
    maxAccounts: 1,
    maxKitchens: 1,
    isPooled: false,
  },
  plus: {
    monthlyCredits: 180,
    dailyGuardrail: 20,
    maxAccounts: 2,
    maxKitchens: 1,
    isPooled: true,
  },
  pro: {
    monthlyCredits: 600,
    dailyGuardrail: 50,
    maxAccounts: 6,
    maxKitchens: 2,
    isPooled: true,
  },
};

const AI_ACTION_COSTS = {
  recipe_text_import: 1,
  recipe_web_import: 1,
  recipe_video_import: 3,
  receipt_ocr: 1,
  recipe_adaptation: 1,
  recipe_translation: 1,
  recipe_price_estimate: 1,
  pantry_meal_suggestion: 1,
};

/**
 * @param {*} value Raw value.
 * @param {number} maxSize Maximum returned string length.
 * @return {string}
 */
function safeString(value, maxSize = 200) {
  return String(value || "").trim().substring(0, maxSize);
}

/**
 * @param {*} value Raw username.
 * @return {string}
 */
function normalizeUsername(value) {
  return safeString(value, 50).toLowerCase();
}

/**
 * @param {string} username Normalized username.
 * @return {boolean}
 */
function validUsername(username) {
  return /^[a-z0-9._]{3,50}$/.test(username);
}

/**
 * @param {*} value Raw value.
 * @return {string}
 */
function normalizedIdPart(value) {
  return safeString(value, 120)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "_")
      .replace(/^_+|_+$/g, "");
}

/**
 * @param {*} value Raw tag/search value.
 * @return {string}
 */
function recipeSlug(value) {
  return safeString(value, 120)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-+|-+$/g, "");
}

/**
 * @param {string} text Searchable text.
 * @param {number=} maxTokens Token cap.
 * @return {Array<string>}
 */
function recipeTokensForText(text, maxTokens = 80) {
  const normalized = safeString(text, 10000)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, " ")
      .trim();
  if (!normalized) return [];

  const tokens = new Set();
  for (const word of normalized.split(/\s+/)) {
    if (word.length < 2) continue;
    tokens.add(word);

    if (word.length >= 4) {
      const prefixLimit = Math.min(word.length, 12);
      for (let end = 3; end <= prefixLimit; end++) {
        tokens.add(word.substring(0, end));
      }
    }

    if (tokens.size >= maxTokens) break;
  }

  return Array.from(tokens).slice(0, maxTokens);
}

/**
 * @param {Object} data Recipe document data.
 * @return {string}
 */
function normalizedRecipeVisibility(data) {
  if (["public", "private", "draft"].includes(data.visibility)) {
    return data.visibility;
  }
  return data.sourceType === "imported" ? "private" : "public";
}

/**
 * @param {Object} data Recipe document data.
 * @return {Object}
 */
function recipeSearchIndexFields(data) {
  const tags = Array.isArray(data.tags) ? data.tags.map(String) : [];
  const hardware = Array.isArray(data.hardware) ?
    data.hardware.map(String) :
    [];
  const ingredients = Array.isArray(data.ingredients) ?
    data.ingredients.map((ingredient) => safeString(ingredient.name, 160)) :
    [];
  const searchableText = [
    data.title,
    data.description,
    data.sourceAuthor,
    data.originRegion,
    data.originalLanguage,
    ...tags,
    ...hardware,
    ...ingredients,
  ].filter(Boolean).join(" ");

  return {
    titleLower: safeString(data.title, 240).toLowerCase(),
    searchTokens: recipeTokensForText(searchableText, 120),
    tagSlugs: Array.from(new Set(tags.map(recipeSlug))).filter(Boolean)
        .slice(0, 40),
    hardwareSlugs: Array.from(new Set(hardware.map(recipeSlug)))
        .filter(Boolean)
        .slice(0, 40),
    language: safeString(data.originalLanguage || "en", 20).toLowerCase(),
    visibility: normalizedRecipeVisibility(data),
  };
}

/**
 * @param {*} value Raw value.
 * @param {number=} fallback Fallback number.
 * @return {number}
 */
function safeNumber(value, fallback = 0) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

/**
 * @param {*} value Raw value.
 * @param {number} min Minimum value.
 * @param {number} max Maximum value.
 * @param {number=} fallback Fallback integer.
 * @return {number}
 */
function clampedInt(value, min, max, fallback = min) {
  const parsed = Math.trunc(safeNumber(value, fallback));
  return Math.min(Math.max(parsed, min), max);
}

/**
 * @param {*} value Raw URL.
 * @param {number=} maxSize Max URL length.
 * @return {string|null}
 */
function safeHttpUrl(value, maxSize = 1500) {
  const text = safeString(value, maxSize);
  if (!text) return null;
  try {
    const url = new URL(text);
    if (url.protocol === "http:" || url.protocol === "https:") {
      return url.toString();
    }
  } catch (_) {
    return null;
  }
  return null;
}

/**
 * @param {*} value Raw list.
 * @param {number} maxItems Item cap.
 * @param {number} maxSize String cap.
 * @return {Array<string>}
 */
function cleanStringList(value, maxItems, maxSize) {
  if (!Array.isArray(value)) return [];
  const result = [];
  const seen = new Set();
  for (const item of value) {
    const text = safeString(item, maxSize);
    if (!text) continue;
    const key = text.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    result.push(text);
    if (result.length >= maxItems) break;
  }
  return result;
}

/**
 * @param {*} value Raw list.
 * @param {number} maxItems Item cap.
 * @return {Array<string>}
 */
function cleanHttpUrlList(value, maxItems) {
  if (!Array.isArray(value)) return [];
  const result = [];
  const seen = new Set();
  for (const item of value) {
    const url = safeHttpUrl(item);
    if (!url) continue;
    const key = url.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    result.push(url);
    if (result.length >= maxItems) break;
  }
  return result;
}

/**
 * @param {*} value Raw ingredients.
 * @return {Array<Object>}
 */
function cleanRecipeIngredients(value) {
  if (!Array.isArray(value)) return [];
  const result = [];
  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const name = safeString(item.name, 160);
    if (!name) continue;
    const unit = safeString(item.unit, 40);
    const quantity = safeNumber(item.quantity, 0);
    const displayName = safeString(
        item.displayName || `${quantity || ""} ${unit} ${name}`.trim(),
        220,
    );
    result.push({
      id: safeString(item.id, 120) || `ingredient_${result.length}`,
      name,
      displayName: displayName || name,
      quantity,
      unit,
      note: safeString(item.note, 500) || null,
      ingredientId: safeString(item.ingredientId, 160) ||
        normalizedIdPart(name),
    });
    if (result.length >= 120) break;
  }
  return result;
}

/**
 * @param {*} value Raw steps.
 * @return {Array<Object>}
 */
function cleanRecipeSteps(value) {
  if (!Array.isArray(value)) return [];
  const result = [];
  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const instruction = safeString(item.instruction, 2000);
    if (!instruction) continue;
    const rawTimers = Array.isArray(item.timers) ? item.timers : [];
    const timers = rawTimers
        .map((timer) => clampedInt(timer, 0, 86400, 0))
        .filter((timer) => timer > 0)
        .slice(0, 20);

    const stepVideoUrls = cleanHttpUrlList(item.videoUrls, 12);
    const videoUrl = safeHttpUrl(item.videoUrl);
    if (stepVideoUrls.length === 0 && videoUrl) {
      stepVideoUrls.push(videoUrl);
    }

    const timestamp = clampedInt(item.videoTimestamp, 0, 86400, 0);
    result.push({
      index: result.length,
      instruction,
      timers,
      imageUrls: cleanHttpUrlList(item.imageUrls, 12),
      videoUrls: stepVideoUrls,
      videoTimestamp: timestamp > 0 ? timestamp : null,
    });
    if (result.length >= 100) break;
  }
  return result;
}

/**
 * @param {*} raw Raw recipe payload from the client preview.
 * @return {Object}
 */
function cleanParsedRecipeImport(raw) {
  const source = raw && typeof raw === "object" ? raw : {};
  const sourceUrl = safeHttpUrl(source.sourceUrl) || null;

  const ingredients = cleanRecipeIngredients(source.ingredients);
  const steps = cleanRecipeSteps(source.steps);
  if (ingredients.length === 0 || steps.length === 0) {
    return {recipe: null, error: "recipe_content_missing"};
  }

  const title = safeString(source.title, 300);
  if (!title) return {recipe: null, error: "title_missing"};

  const imageUrls = cleanHttpUrlList(source.imageUrls, 30);
  const mainImageUrl = safeHttpUrl(source.mainImageUrl) ||
    (imageUrls.length > 0 ? imageUrls[0] : null);
  const remainingImageUrls = mainImageUrl ?
    imageUrls.filter((url) => url !== mainImageUrl) :
    imageUrls;

  const recipe = {
    title,
    description: safeString(source.description, 3000),
    ingredients,
    steps,
    authorId: SOURCE_IMPORT_AUTHOR_ID,
    createdAt: FieldValue.serverTimestamp(),
    servings: clampedInt(source.servings, 1, 100, 1),
    sourceType: "imported",
    sourceUrl,
    sourceAuthor: safeString(source.sourceAuthor, 300) || null,
    originalLanguage: safeString(source.originalLanguage, 100) || "en",
    tags: cleanStringList(source.tags, 30, 50).map((tag) => tag.toLowerCase()),
    imageUrls: remainingImageUrls.slice(0, 29),
    videoUrl: safeHttpUrl(source.videoUrl),
    mainImageUrl,
    thumbnailUrl: safeHttpUrl(source.thumbnailUrl),
    notes: safeString(source.notes, 3000) || null,
    portionSize: safeString(source.portionSize, 100) || null,
    hardware: cleanStringList(source.hardware, 30, 80),
    originRegion: safeString(source.originRegion, 200) || null,
    translations: source.translations && typeof source.translations === "object" ?
      source.translations :
      {},
    variations: {},
    visibility: "public",
  };

  Object.assign(recipe, recipeSearchIndexFields(recipe));
  return {recipe, error: null};
}

/**
 * @param {*} value Raw generated estimates.
 * @param {string} region Region from import request.
 * @param {string} currency Currency from import request.
 * @return {Array<Object>}
 */
function cleanGeneratedNationalEstimates(value, region, currency) {
  if (!Array.isArray(value)) return [];
  const cleanRegion = safeString(region, 80);
  const cleanCurrency = safeString(currency, 10).toUpperCase();
  if (!cleanRegion || !cleanCurrency) return [];

  const result = [];
  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const ingredient = safeString(item.ingredient, 160);
    const ingredientId = safeString(item.ingredientId, 160) ||
      normalizedIdPart(ingredient);
    const estimatedPrice = safeNumber(item.estimatedPrice || item.price, 0);
    if (!ingredient || !ingredientId || estimatedPrice <= 0) continue;

    const estimateRegion = safeString(item.region || cleanRegion, 80);
    const estimateCurrency = safeString(
        item.currency || cleanCurrency,
        10,
    ).toUpperCase();
    if (estimateRegion !== cleanRegion || estimateCurrency !== cleanCurrency) {
      continue;
    }

    const minPrice = safeNumber(item.minPrice, estimatedPrice);
    const maxPrice = safeNumber(item.maxPrice, estimatedPrice);
    result.push({
      id: safeString(item.id, 400) ||
        [
          ingredientId,
          normalizedIdPart(cleanRegion),
          normalizedIdPart(cleanCurrency),
          normalizedIdPart(item.quantity || 1),
          normalizedIdPart(item.unit || "pcs"),
        ].filter(Boolean).join("_"),
      ingredientId,
      ingredient,
      region: cleanRegion,
      currency: cleanCurrency,
      quantity: Math.max(safeNumber(item.quantity, 1), 0.000001),
      unit: safeString(item.unit, 80) || "pcs",
      estimatedPrice,
      minPrice: Math.min(minPrice, estimatedPrice),
      maxPrice: Math.max(maxPrice, estimatedPrice),
      confidence: Math.min(Math.max(safeNumber(item.confidence, 0.45), 0), 1),
    });
    if (result.length >= 120) break;
  }
  return result;
}

/**
 * @param {*} value Raw generated estimates.
 * @param {string} fallbackRegion Fallback region from import request.
 * @param {string} fallbackCurrency Fallback currency from import request.
 * @return {Array<Object>}
 */
function cleanGeneratedNationalEstimatesForImport(
    value,
    fallbackRegion,
    fallbackCurrency,
) {
  if (!Array.isArray(value)) return [];
  const result = [];
  const cleanFallbackRegion = safeString(fallbackRegion, 80);
  const cleanFallbackCurrency = safeString(
      fallbackCurrency,
      10,
  ).toUpperCase();

  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const region = safeString(item.region || cleanFallbackRegion, 80);
    const currency = safeString(
        item.currency || cleanFallbackCurrency,
        10,
    ).toUpperCase();
    if (!region || !currency) continue;
    const cleaned = cleanGeneratedNationalEstimates([item], region, currency);
    if (cleaned.length === 0) continue;
    result.push(cleaned[0]);
    if (result.length >= 240) break;
  }

  return result;
}

/**
 * @param {Array<Object>} estimates Generated estimates.
 * @return {Array<{region: string, currency: string, estimates: Array<Object>}>}
 */
function generatedEstimateGroups(estimates) {
  const groups = new Map();
  for (const estimate of estimates) {
    const region = safeString(estimate.region, 80);
    const currency = safeString(estimate.currency, 10).toUpperCase();
    if (!region || !currency) continue;
    const key = `${region}\u0000${currency}`;
    if (!groups.has(key)) {
      groups.set(key, {region, currency, estimates: []});
    }
    groups.get(key).estimates.push(estimate);
  }
  return Array.from(groups.values());
}

/**
 * @param {Object} recipe Cleaned recipe.
 * @return {string}
 */
function recipeIngredientRevision(recipe) {
  const payload = Array.isArray(recipe.ingredients) ?
    recipe.ingredients.map((ingredient) => ({
      id: safeString(ingredient.id, 120),
      ingredientId: safeString(ingredient.ingredientId, 160) || null,
      name: safeString(ingredient.name, 160).toLowerCase(),
      quantity: safeNumber(ingredient.quantity, 0),
      unit: safeString(ingredient.unit, 40).toLowerCase(),
    })) :
    [];
  return crypto
      .createHash("sha256")
      .update(JSON.stringify(payload))
      .digest("hex");
}

/**
 * @param {string} recipeId Recipe id.
 * @param {string} region Region.
 * @param {string} currency Currency.
 * @param {number} servings Servings.
 * @param {string} ingredientRevision Revision hash.
 * @return {string}
 */
function recipeCostSidecarId(
    recipeId,
    region,
    currency,
    servings,
    ingredientRevision,
) {
  return [
    normalizedIdPart(recipeId),
    normalizedIdPart(region),
    normalizedIdPart(currency),
    String(servings),
    ingredientRevision,
  ].filter(Boolean).join("_");
}

/**
 * @param {Object} ingredient Recipe ingredient.
 * @param {Map<string, Object>} estimateMap Estimates by identity.
 * @return {Object|null}
 */
function matchedGeneratedEstimate(ingredient, estimateMap) {
  const ingredientId = safeString(ingredient.ingredientId, 160).toLowerCase();
  if (ingredientId && estimateMap.has(ingredientId)) {
    return estimateMap.get(ingredientId);
  }
  const name = normalizedIdPart(ingredient.name);
  if (name && estimateMap.has(name)) return estimateMap.get(name);

  for (const [key, estimate] of estimateMap.entries()) {
    if (!name || !key) continue;
    if (name === key || name.includes(key) || key.includes(name)) {
      return estimate;
    }
  }
  return null;
}

/**
 * @param {Object} params Build params.
 * @return {Object|null}
 */
function buildGeneratedRecipeCostSidecar(params) {
  const recipe = params.recipe;
  const recipeId = safeString(params.recipeId, 160);
  const region = safeString(params.region, 80);
  const currency = safeString(params.currency, 10).toUpperCase();
  const estimates = params.estimates || [];
  if (!recipeId || !region || !currency || estimates.length === 0) return null;

  const estimateMap = new Map();
  for (const estimate of estimates) {
    estimateMap.set(safeString(estimate.id, 400).toLowerCase(), estimate);
    estimateMap.set(safeString(estimate.ingredientId, 160).toLowerCase(),
        estimate);
    estimateMap.set(normalizedIdPart(estimate.ingredient), estimate);
  }

  const ingredientCosts = [];
  for (const ingredient of recipe.ingredients || []) {
    const estimate = matchedGeneratedEstimate(ingredient, estimateMap);
    if (!estimate) continue;
    ingredientCosts.push({
      ingredientRowId: safeString(ingredient.id, 120),
      ingredientId: safeString(estimate.ingredientId, 160),
      ingredient: safeString(ingredient.name, 160),
      quantity: Math.max(safeNumber(ingredient.quantity, 1), 0.000001),
      unit: safeString(ingredient.unit, 80) || "pcs",
      estimatedPrice: estimate.estimatedPrice,
      minPrice: estimate.minPrice,
      maxPrice: estimate.maxPrice,
      currency: estimate.currency,
      source: "generated_national",
      confidence: estimate.confidence,
      sourceId: estimate.id,
    });
    if (ingredientCosts.length >= 120) break;
  }
  if (ingredientCosts.length === 0) return null;

  const totalCost = ingredientCosts.reduce(
      (total, item) => total + item.estimatedPrice,
      0,
  );
  const totalMin = ingredientCosts.reduce(
      (total, item) => total + item.minPrice,
      0,
  );
  const totalMax = ingredientCosts.reduce(
      (total, item) => total + item.maxPrice,
      0,
  );
  const servings = Math.max(clampedInt(recipe.servings, 1, 1000, 1), 1);
  const ingredientRevision = recipeIngredientRevision(recipe);
  const id = recipeCostSidecarId(
      recipeId,
      region,
      currency,
      servings,
      ingredientRevision,
  );
  const now = new Date();
  const expires = new Date(now.getTime() + 14 * 24 * 60 * 60 * 1000);

  return {
    id,
    userId: "parser_import",
    recipeId,
    region,
    currency,
    servings,
    ingredientRevision,
    totalCost,
    totalMin,
    totalMax,
    pricePerServing: totalCost / servings,
    priceCount: ingredientCosts.length,
    sources: ["generated_national"],
    ingredientCosts,
    generatedAt: Timestamp.fromDate(now),
    updatedAt: Timestamp.fromDate(now),
    expiresAt: Timestamp.fromDate(expires),
    sourceJobId: safeString(params.sourceJobId, 160) || null,
    sourceUrl: safeHttpUrl(recipe.sourceUrl),
    schemaVersion: 1,
  };
}

/**
 * @param {Object} params Persist params.
 * @return {Promise<void>}
 */
async function writeGeneratedRecipeCostSidecar(params) {
  const sidecar = buildGeneratedRecipeCostSidecar(params);
  if (!sidecar) return;
  await db
      .collection("recipe_generated_price_sidecars")
      .doc(sidecar.id)
      .set(sidecar, {merge: true});
}

/**
 * @param {Object} params Persist params with multi-region estimates.
 * @return {Promise<void>}
 */
async function writeGeneratedRecipeCostSidecars(params) {
  const groups = generatedEstimateGroups(params.estimates || []);
  for (const group of groups) {
    await writeGeneratedRecipeCostSidecar({
      ...params,
      region: group.region,
      currency: group.currency,
      estimates: group.estimates,
    });
  }
}

const RELATIONSHIP_GRADES = new Set([
  "template_variation",
  "custom_variation",
  "major_adaptation",
  "new_recipe_candidate",
]);

/**
 * @param {*} value Raw relationship grade.
 * @param {string} variationKind Sanitized requested variation kind.
 * @return {string}
 */
function normalizedRelationshipGrade(value, variationKind) {
  const normalized = safeString(value, 80)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "_")
      .replace(/^_+|_+$/g, "");
  if (RELATIONSHIP_GRADES.has(normalized)) return normalized;
  return variationKind === "template" ?
    "template_variation" :
    "custom_variation";
}

/**
 * @param {string} grade Normalized relationship grade.
 * @return {string}
 */
function defaultRelationshipReason(grade) {
  if (grade === "new_recipe_candidate") {
    return "The generated result is better treated as an inspired recipe.";
  }
  if (grade === "major_adaptation") {
    return "The generated result changes a major part of the recipe.";
  }
  return "The generated result remains connected to the parent recipe.";
}

/**
 * @param {*} raw Raw variation payload from the client AI preview.
 * @param {Object} parent Parent public recipe document data.
 * @param {Object} meta Sanitized variation metadata.
 * @return {Object}
 */
function cleanPublicVariationRecipe(raw, parent, meta) {
  const source = raw && typeof raw === "object" ? raw : {};
  const relationshipGrade = normalizedRelationshipGrade(
      source.relationshipGrade,
      meta.variationKind,
  );
  const relationshipReason = safeString(source.relationshipReason, 500) ||
    defaultRelationshipReason(relationshipGrade);
  const inspiredRecipe = relationshipGrade === "new_recipe_candidate";

  const ingredients = cleanRecipeIngredients(source.ingredients);
  const steps = cleanRecipeSteps(source.steps);
  if (ingredients.length === 0 || steps.length === 0) {
    return {recipe: null, error: "recipe_content_missing"};
  }

  const title = safeString(source.title, 300);
  if (!title) return {recipe: null, error: "title_missing"};

  const sourceImageUrls = cleanHttpUrlList(source.imageUrls, 30);
  const parentImageUrls = cleanHttpUrlList(parent.imageUrls, 30);
  const imageUrls = sourceImageUrls.length > 0 ? sourceImageUrls : parentImageUrls;
  const mainImageUrl = safeHttpUrl(source.mainImageUrl) ||
    safeHttpUrl(parent.mainImageUrl) ||
    (imageUrls.length > 0 ? imageUrls[0] : null);
  const remainingImageUrls = mainImageUrl ?
    imageUrls.filter((url) => url !== mainImageUrl) :
    imageUrls;

  const recipe = {
    title,
    description: safeString(source.description, 3000) ||
      safeString(parent.description, 3000),
    ingredients,
    steps,
    authorId: SLERA_VARIATION_AUTHOR_ID,
    createdAt: FieldValue.serverTimestamp(),
    servings: clampedInt(source.servings, 1, 100, parent.servings || 1),
    sourceType: inspiredRecipe ? "manual" : "variation",
    sourceUrl: safeHttpUrl(source.sourceUrl) || safeHttpUrl(parent.sourceUrl),
    sourceAuthor: "SLERA",
    originalLanguage: safeString(
        source.originalLanguage || parent.originalLanguage || "en",
        100,
    ),
    tags: cleanStringList(source.tags, 30, 50).map((tag) => tag.toLowerCase()),
    imageUrls: remainingImageUrls.slice(0, 29),
    videoUrl: safeHttpUrl(source.videoUrl) || safeHttpUrl(parent.videoUrl),
    mainImageUrl,
    thumbnailUrl: safeHttpUrl(source.thumbnailUrl) ||
      safeHttpUrl(parent.thumbnailUrl),
    notes: safeString(source.notes, 3000) || null,
    portionSize: safeString(source.portionSize, 100) ||
      safeString(parent.portionSize, 100) ||
      null,
    hardware: cleanStringList(source.hardware, 30, 80),
    originRegion: safeString(source.originRegion || parent.originRegion, 200) ||
      null,
    translations: {},
    variations: {},
    visibility: "public",
    parentRecipeId: inspiredRecipe ? null : meta.parentRecipeId,
    variationKind: inspiredRecipe ? null : meta.variationKind,
    goalKey: inspiredRecipe ? null : meta.goalKey,
    generatedGoalSummary: meta.goal,
    relationshipGrade,
    relationshipReason,
    inspiredByRecipeId: inspiredRecipe ? meta.parentRecipeId : null,
    inspiredByVariationRequest: inspiredRecipe ? meta.goal : null,
  };

  Object.assign(recipe, recipeSearchIndexFields(recipe));
  return {recipe, error: null};
}

/**
 * @param {string} parentRecipeId Parent recipe id.
 * @param {string} goalKey Sanitized goal key.
 * @return {string}
 */
function templateVariationDocId(parentRecipeId, goalKey) {
  return `${normalizedIdPart(parentRecipeId)}_var_${normalizedIdPart(goalKey)}`;
}

/**
 * @param {Object} params Price contribution location parts.
 * @return {string}
 */
function ingredientPriceDocId({ingredientId, region, city}) {
  const base = [
    normalizedIdPart(ingredientId),
    normalizedIdPart(region),
  ].filter(Boolean);

  const cleanCity = normalizedIdPart(city);
  if (cleanCity) base.push(cleanCity);

  return base.join("_");
}

/**
 * @param {string=} tier Raw tier value.
 * @return {string}
 */
function normalizedSubscriptionTier(tier) {
  const normalized = safeString(tier, 20).toLowerCase();
  return AI_TIERS[normalized] ? normalized : "free";
}

/**
 * @param {Object=} userData Private user document data.
 * @return {Object}
 */
function entitlementForUserData(userData = {}) {
  const tier = normalizedSubscriptionTier(userData.subscriptionTier || userData.tier);
  return AI_TIERS[tier] || AI_TIERS.free;
}

/**
 * @param {Date} date Current date.
 * @return {string}
 */
function aiCreditPeriodId(date) {
  return date.toISOString().substring(0, 7);
}

/**
 * @param {Date} date Current date.
 * @return {string}
 */
function aiCreditDayId(date) {
  return date.toISOString().substring(0, 10);
}

/**
 * @param {Object} req HTTP request.
 * @return {Promise<Object|null>}
 */
async function verifyRequestUser(req) {
  const header = req.get("authorization") || "";
  const match = header.match(/^Bearer (.+)$/i);
  if (!match) return null;

  try {
    return await getAuth().verifyIdToken(match[1]);
  } catch (error) {
    logger.warn("Failed to verify ID token", {message: error.message});
    return null;
  }
}

/**
 * @param {string} uid User id.
 * @return {Promise<Object>}
 */
async function resolveAiCreditAccount(uid) {
  const userDoc = await db.collection("users").doc(uid).get();
  const userData = userDoc.data() || {};
  const tier = normalizedSubscriptionTier(userData.subscriptionTier || userData.tier);
  const entitlement = AI_TIERS[tier];

  if (entitlement.isPooled) {
    const householdId = safeString(userData.currentHouseholdId, 128);
    if (householdId) {
      const householdDoc = await db.collection("households").doc(householdId).get();
      const householdData = householdDoc.data() || {};
      const memberIds = Array.isArray(householdData.memberIds) ? householdData.memberIds : [];
      if (householdDoc.exists && memberIds.includes(uid)) {
        return {
          accountId: `household_${householdId}`,
          ownerType: "household",
          ownerId: householdId,
          tier,
          entitlement,
        };
      }
    }
  }

  return {
    accountId: `user_${uid}`,
    ownerType: "user",
    ownerId: uid,
    tier: "free",
    entitlement: AI_TIERS.free,
  };
}

/**
 * @param {string} uid User id.
 * @param {Object} account Account document data.
 * @return {Promise<boolean>}
 */
async function canAccessAiCreditAccount(uid, account) {
  if (!account) return false;
  if (account.ownerType === "user") return account.ownerId === uid;
  if (account.ownerType !== "household") return false;

  const householdId = safeString(account.ownerId, 128);
  if (!householdId) return false;

  const householdDoc = await db.collection("households").doc(householdId).get();
  const household = householdDoc.data() || {};
  const memberIds = Array.isArray(household.memberIds) ? household.memberIds : [];
  return householdDoc.exists && memberIds.includes(uid);
}

/**
 * @param {Object} params Reward event fields.
 * @return {Promise<void>}
 */
async function createPendingRewardEvent({userId, type, sourceId, points, metadata}) {
  if (!userId) return;
  await db.collection("reward_events").add({
    userId,
    type,
    sourceId,
    points,
    status: "pending_validation",
    metadata: metadata || {},
    createdAt: FieldValue.serverTimestamp(),
  });
}

/**
 * Creates a notification for a user.
 */
async function createNotification({userId, title, body, type, metadata}) {
  if (!userId) return;
  try {
    await db.collection("notifications").add({
      userId,
      title,
      body,
      type: type || NOTIFICATION_TYPE.SYSTEM,
      timestamp: FieldValue.serverTimestamp(),
      isRead: false,
      metadata: metadata || {},
    });
  } catch (error) {
    logger.error("Failed to create notification", {error: error.message, userId});
  }
}

exports.resolveusername = onRequest(
    {
      cors: true,
      region: USERNAME_LOOKUP_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const username = normalizeUsername(req.body && req.body.username);

      if (!validUsername(username)) {
        return res.status(400).json({error: "invalid-username"});
      }

      const reservationDoc = await db.collection("usernames").doc(username).get();
      const reservation = reservationDoc.data() || {};
      const userId = safeString(reservation.userId, 128);

      if (!reservationDoc.exists || !userId) {
        return res.status(404).json({error: "username-not-found"});
      }

      const userDoc = await db.collection("users").doc(userId).get();
      const email = safeString((userDoc.data() || {}).email, 320);
      if (!email.includes("@")) {
        return res.status(404).json({error: "email-not-found"});
      }

      return res.status(200).json({email});
    },
);

exports.updateusername = onRequest(
    {
      cors: true,
      region: USERNAME_LOOKUP_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const username = normalizeUsername(req.body && req.body.username);
      if (!validUsername(username)) {
        return res.status(400).json({error: "invalid-username"});
      }

      const result = await db.runTransaction(async (transaction) => {
        const userRef = db.collection("users").doc(decoded.uid);
        const publicRef = db.collection("users_public").doc(decoded.uid);
        const usernameRef = db.collection("usernames").doc(username);

        const userSnapshot = await transaction.get(userRef);
        const usernameSnapshot = await transaction.get(usernameRef);
        if (!userSnapshot.exists) {
          return {status: 404, body: {error: "user-not-found"}};
        }

        const userData = userSnapshot.data() || {};
        const currentUsername = normalizeUsername(userData.username);

        if (usernameSnapshot.exists) {
          const ownerId = safeString(usernameSnapshot.data().userId, 128);
          if (ownerId !== decoded.uid) {
            return {status: 409, body: {error: "username-already-in-use"}};
          }
        }

        if (currentUsername && currentUsername !== username) {
          const currentUsernameRef = db.collection("usernames").doc(currentUsername);
          const currentUsernameSnapshot = await transaction.get(currentUsernameRef);
          const ownerId = currentUsernameSnapshot.exists ?
            safeString(currentUsernameSnapshot.data().userId, 128) :
            "";

          if (ownerId === decoded.uid) {
            transaction.delete(currentUsernameRef);
          }
        }

        const now = FieldValue.serverTimestamp();
        transaction.set(
            usernameRef,
            {
              userId: decoded.uid,
              createdAt: usernameSnapshot.exists ?
                usernameSnapshot.data().createdAt || now :
                now,
              updatedAt: now,
            },
            {merge: true},
        );
        transaction.set(
            userRef,
            {
              username,
              updatedAt: now,
            },
            {merge: true},
        );
        transaction.set(
            publicRef,
            {
              username,
              displayName: safeString(userData.displayName, 100) || username,
              updatedAt: now,
            },
            {merge: true},
        );

        return {status: 200, body: {username}};
      });

      return res.status(result.status).json(result.body);
    },
);

exports.invitehouseholdmember = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      const invitedUserId = safeString(req.body && req.body.userId, 128);
      if (!householdId || !invitedUserId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const invitedUserRef = db.collection("users").doc(invitedUserId);

      const result = await db.runTransaction(async (transaction) => {
        const householdSnapshot = await transaction.get(householdRef);
        const invitedSnapshot = await transaction.get(invitedUserRef);
        if (!householdSnapshot.exists || !invitedSnapshot.exists) {
          return {status: 404, body: {error: "not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);
        if (ownerId !== decoded.uid) {
          return {status: 403, body: {error: "forbidden"}};
        }

        const ownerSnapshot = await transaction.get(
            db.collection("users").doc(ownerId),
        );
        const entitlement = entitlementForUserData(ownerSnapshot.data() || {});
        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];
        const nextMemberIds = memberIds.includes(invitedUserId) ?
          memberIds :
          [...memberIds, invitedUserId];

        if (nextMemberIds.length > entitlement.maxAccounts) {
          return {
            status: 409,
            body: {
              error: "member-limit",
              maxAccounts: entitlement.maxAccounts,
            },
          };
        }

        transaction.update(householdRef, {
          memberIds: nextMemberIds,
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(invitedUserRef, {
          currentHouseholdId: householdId,
        });

        return {
          status: 200,
          body: {
            ok: true,
            memberCount: nextMemberIds.length,
            maxAccounts: entitlement.maxAccounts,
          },
        };
      });

      return res.status(result.status).json(result.body);
    },
);

exports.removehouseholdmember = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      const memberId = safeString(req.body && req.body.userId, 128);
      if (!householdId || !memberId || memberId === decoded.uid) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const memberRef = db.collection("users").doc(memberId);

      const result = await db.runTransaction(async (transaction) => {
        const householdSnapshot = await transaction.get(householdRef);
        const memberSnapshot = await transaction.get(memberRef);
        if (!householdSnapshot.exists || !memberSnapshot.exists) {
          return {status: 404, body: {error: "not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);
        if (ownerId !== decoded.uid) {
          return {status: 403, body: {error: "forbidden"}};
        }

        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];
        const nextMemberIds = memberIds.filter((id) => id !== memberId);
        if (!nextMemberIds.includes(ownerId)) {
          return {status: 400, body: {error: "invalid-request"}};
        }

        transaction.update(householdRef, {
          memberIds: nextMemberIds,
          updatedAt: FieldValue.serverTimestamp(),
        });

        const member = memberSnapshot.data() || {};
        if (safeString(member.currentHouseholdId, 128) === householdId) {
          transaction.update(memberRef, {
            currentHouseholdId: null,
          });
        }

        return {
          status: 200,
          body: {ok: true, memberCount: nextMemberIds.length},
        };
      });

      return res.status(result.status).json(result.body);
    },
);

exports.spendaicredit = onRequest(
    {
      cors: true,
      region: AI_CREDIT_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({
          allowed: false,
          reason: "unauthenticated",
        });
      }

      const action = safeString(req.body && req.body.action, 80);
      const cost = AI_ACTION_COSTS[action];
      if (!cost) {
        return res.status(400).json({
          allowed: false,
          reason: "invalid_action",
        });
      }

      const now = new Date();
      const periodId = aiCreditPeriodId(now);
      const dayId = aiCreditDayId(now);
      const account = await resolveAiCreditAccount(decoded.uid);
      const accountRef = db.collection("ai_credit_accounts").doc(account.accountId);
      const periodRef = accountRef.collection("periods").doc(periodId);
      const sourceId = safeString(req.body && req.body.sourceId, 240);

      const result = await db.runTransaction(async (transaction) => {
        const periodSnapshot = await transaction.get(periodRef);
        const period = periodSnapshot.exists ? periodSnapshot.data() : {};

        let monthlyUsed = Number(period.monthlyUsed || 0);
        let dailyUsed = Number(period.dailyUsed || 0);
        const sameGrant = periodSnapshot.exists &&
          period.tier === account.tier &&
          Number(period.monthlyGranted || 0) === account.entitlement.monthlyCredits;

        if (!sameGrant) {
          monthlyUsed = 0;
          dailyUsed = 0;
        } else if (period.dailyDate !== dayId) {
          dailyUsed = 0;
        }

        const remainingMonthly = account.entitlement.monthlyCredits - monthlyUsed;
        const remainingDaily = account.entitlement.dailyGuardrail - dailyUsed;
        const accountPayload = {
          ownerType: account.ownerType,
          ownerId: account.ownerId,
          tier: account.tier,
          monthlyCredits: account.entitlement.monthlyCredits,
          dailyGuardrail: account.entitlement.dailyGuardrail,
          maxAccounts: account.entitlement.maxAccounts,
          maxKitchens: account.entitlement.maxKitchens,
          updatedAt: FieldValue.serverTimestamp(),
        };
        const periodPayload = {
          tier: account.tier,
          monthlyGranted: account.entitlement.monthlyCredits,
          monthlyUsed,
          dailyGuardrail: account.entitlement.dailyGuardrail,
          dailyUsed,
          dailyDate: dayId,
          updatedAt: FieldValue.serverTimestamp(),
        };

        if (!periodSnapshot.exists || !sameGrant) {
          periodPayload.createdAt = FieldValue.serverTimestamp();
        }

        transaction.set(accountRef, accountPayload, {merge: true});
        transaction.set(periodRef, periodPayload, {merge: true});

        if (remainingMonthly < cost) {
          return {
            allowed: false,
            reason: "insufficient_credits",
            cost,
            remainingMonthly,
            remainingDaily,
            accountId: account.accountId,
            periodId,
          };
        }

        if (remainingDaily < cost) {
          return {
            allowed: false,
            reason: "daily_guardrail",
            cost,
            remainingMonthly,
            remainingDaily,
            accountId: account.accountId,
            periodId,
          };
        }

        const ledgerRef = periodRef.collection("ledger").doc();
        transaction.set(periodRef, {
          monthlyUsed: monthlyUsed + cost,
          dailyUsed: dailyUsed + cost,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        transaction.set(ledgerRef, {
          userId: decoded.uid,
          action,
          cost,
          sourceId,
          dayId,
          status: "spent",
          createdAt: FieldValue.serverTimestamp(),
        });

        return {
          allowed: true,
          accountId: account.accountId,
          periodId,
          ledgerId: ledgerRef.id,
          action,
          cost,
          remainingMonthly: remainingMonthly - cost,
          remainingDaily: remainingDaily - cost,
        };
      });

      return res.status(200).json(result);
    },
);

exports.refundaicredit = onRequest(
    {
      cors: true,
      region: AI_CREDIT_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({refunded: false, reason: "unauthenticated"});
      }

      const accountId = safeString(req.body && req.body.accountId, 180);
      const periodId = safeString(req.body && req.body.periodId, 20);
      const ledgerId = safeString(req.body && req.body.ledgerId, 180);
      if (!accountId || !periodId || !ledgerId) {
        return res.status(400).json({refunded: false, reason: "invalid_request"});
      }

      const accountRef = db.collection("ai_credit_accounts").doc(accountId);
      const accountSnapshot = await accountRef.get();
      const account = accountSnapshot.data();
      if (!accountSnapshot.exists || !(await canAccessAiCreditAccount(decoded.uid, account))) {
        return res.status(403).json({refunded: false, reason: "forbidden"});
      }

      const periodRef = accountRef.collection("periods").doc(periodId);
      const ledgerRef = periodRef.collection("ledger").doc(ledgerId);
      const result = await db.runTransaction(async (transaction) => {
        const ledgerSnapshot = await transaction.get(ledgerRef);
        if (!ledgerSnapshot.exists) return {refunded: false, reason: "not_found"};

        const ledger = ledgerSnapshot.data() || {};
        if (ledger.userId !== decoded.uid || ledger.status === "refunded") {
          return {refunded: ledger.status === "refunded"};
        }

        const cost = Number(ledger.cost || 0);
        if (!Number.isFinite(cost) || cost <= 0) {
          return {refunded: false, reason: "invalid_cost"};
        }

        const periodSnapshot = await transaction.get(periodRef);
        const period = periodSnapshot.data() || {};
        const nextMonthlyUsed = Math.max(0, Number(period.monthlyUsed || 0) - cost);
        const sameDay = period.dailyDate === ledger.dayId;
        const nextDailyUsed = sameDay ? Math.max(0, Number(period.dailyUsed || 0) - cost) : period.dailyUsed || 0;

        transaction.set(periodRef, {
          monthlyUsed: nextMonthlyUsed,
          dailyUsed: nextDailyUsed,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        transaction.update(ledgerRef, {
          status: "refunded",
          refundedAt: FieldValue.serverTimestamp(),
        });

        return {refunded: true};
      });

      return res.status(200).json(result);
    },
);

exports.importparsedrecipe = onRequest(
    {
      cors: true,
      region: RECIPE_IMPORT_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const body = req.body || {};
      const payload = body.recipe || body;
      const cleaned = cleanParsedRecipeImport(payload);
      if (cleaned.error || !cleaned.recipe) {
        return res.status(400).json({error: cleaned.error || "invalid_recipe"});
      }
      const priceRegion = safeString(body.priceRegion, 80);
      const priceCurrency = safeString(body.priceCurrency, 10).toUpperCase();
      const sourceJobId = safeString(body.sourceJobId, 160);
      const generatedEstimates = cleanGeneratedNationalEstimatesForImport(
          body.nationalPriceEstimates,
          priceRegion,
          priceCurrency,
      );

      try {
        let existing = {empty: true};
        if (cleaned.recipe.sourceUrl) {
          existing = await db
              .collection("recipes")
              .where("sourceUrl", "==", cleaned.recipe.sourceUrl)
              .where("visibility", "==", "public")
              .limit(1)
              .get();
        }
        if (!existing.empty) {
          const existingDoc = existing.docs[0];
          await writeGeneratedRecipeCostSidecars({
            recipeId: existingDoc.id,
            recipe: existingDoc.data() || cleaned.recipe,
            estimates: generatedEstimates,
            sourceJobId,
          });
          return res.status(200).json({recipeId: existingDoc.id});
        }

        const doc = db.collection("recipes").doc();
        await doc.set({
          id: doc.id,
          ...cleaned.recipe,
        });
        await writeGeneratedRecipeCostSidecars({
          recipeId: doc.id,
          recipe: {id: doc.id, ...cleaned.recipe},
          estimates: generatedEstimates,
          sourceJobId,
        });

        return res.status(200).json({recipeId: doc.id});
      } catch (error) {
        logger.error("Parsed recipe import failed", {
          message: error.message,
          userId: decoded.uid,
          sourceUrl: cleaned.recipe.sourceUrl,
        });
        return res.status(500).json({error: "internal"});
      }
    },
);

exports.publishpublicvariation = onRequest(
    {
      cors: true,
      region: VARIATION_REGION,
      enforceAppCheck: true,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const body = req.body || {};
      const parentRecipeId = safeString(body.parentRecipeId, 160);
      const requestedKind = safeString(body.variationKind, 40).toLowerCase();
      const variationKind = requestedKind === "template" ?
        "template" :
        "custom";
      const goal = safeString(body.goal, 300);
      const goalKey = normalizedIdPart(body.goalKey || goal || "custom");
      if (!parentRecipeId || !goal || !goalKey) {
        return res.status(400).json({error: "invalid_variation_request"});
      }

      try {
        const parentRef = db.collection("recipes").doc(parentRecipeId);
        const parentDoc = await parentRef.get();
        const parent = parentDoc.data() || {};
        if (!parentDoc.exists || parent.visibility !== "public") {
          return res.status(404).json({error: "parent_not_found"});
        }
        if (parent.sourceType === "variation") {
          return res.status(400).json({error: "nested_variation"});
        }

        const cleaned = cleanPublicVariationRecipe(body.recipe, parent, {
          parentRecipeId,
          variationKind,
          goalKey,
          goal,
        });
        if (cleaned.error || !cleaned.recipe) {
          return res.status(400).json({
            error: cleaned.error || "invalid_variation",
          });
        }

        const recipes = db.collection("recipes");
        const publishedAs = cleaned.recipe.sourceType === "manual" ?
          "inspired_recipe" :
          "variation";
        const usesTemplateSlot = publishedAs === "variation" &&
          variationKind === "template";
        const docRef = usesTemplateSlot ?
          recipes.doc(templateVariationDocId(parentRecipeId, goalKey)) :
          recipes.doc();

        const result = await db.runTransaction(async (transaction) => {
          const existingDoc = await transaction.get(docRef);
          if (existingDoc.exists) {
            const existing = existingDoc.data() || {};
            return {
              recipeId: docRef.id,
              reusedExisting: true,
              publishedAs: "variation",
              relationshipGrade: existing.relationshipGrade ||
                cleaned.recipe.relationshipGrade,
            };
          }

          transaction.set(docRef, {
            id: docRef.id,
            ...cleaned.recipe,
          });
          transaction.set(
              db.collection("recipe_variation_audits").doc(docRef.id),
              {
                recipeId: docRef.id,
                parentRecipeId,
                requesterUserId: decoded.uid,
                variationKind,
                goalKey,
                goal,
                publishedAs,
                relationshipGrade: cleaned.recipe.relationshipGrade,
                relationshipReason: cleaned.recipe.relationshipReason,
                createdAt: FieldValue.serverTimestamp(),
              },
              {merge: false},
          );
          return {
            recipeId: docRef.id,
            reusedExisting: false,
            publishedAs,
            relationshipGrade: cleaned.recipe.relationshipGrade,
          };
        });

        return res.status(200).json(result);
      } catch (error) {
        logger.error("Public variation publish failed", {
          message: error.message,
          userId: decoded.uid,
          parentRecipeId,
          goalKey,
        });
        return res.status(500).json({error: "internal"});
      }
    },
);

exports.backfillrecipesearchindex = onRequest(async (req, res) => {
  try {
    const decoded = await verifyRequestUser(req);
    if (!decoded) {
      return res.status(401).json({updated: 0, reason: "unauthenticated"});
    }

    if (decoded.admin !== true) {
      return res.status(403).json({updated: 0, reason: "forbidden"});
    }

    const limit = Math.min(
        Math.max(Number(req.query.limit || 200), 1),
        400,
    );
    const after = safeString(req.query.after, 200);
    let query = db
        .collection("recipes")
        .orderBy(FieldPath.documentId())
        .limit(limit);

    if (after) {
      query = query.startAfter(after);
    }

    const snapshot = await query.get();
    if (snapshot.empty) {
      return res.status(200).json({updated: 0, done: true});
    }

    const batch = db.batch();
    let updated = 0;
    let nextAfter = "";

    snapshot.docs.forEach((doc) => {
      const data = doc.data() || {};
      batch.set(doc.ref, recipeSearchIndexFields(data), {merge: true});
      updated++;
      nextAfter = doc.id;
    });

    await batch.commit();
    return res.status(200).json({
      updated,
      done: snapshot.size < limit,
      nextAfter,
    });
  } catch (error) {
    logger.error("Recipe search index backfill failed", {
      message: error.message,
    });
    return res.status(500).json({updated: 0, reason: "internal"});
  }
});

exports.onFollowCreated = onDocumentCreated(
    "follows/{followId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const followerId = safeString(data.followerId, 128);
      const followingId = safeString(data.followingId, 128);
      if (!followerId || !followingId || followerId === followingId) return;

      const followerDoc = await db
          .collection("users_public")
          .doc(followerId)
          .get();
      const follower = followerDoc.data() || {};
      const followerName =
        safeString(follower.displayName, 80) ||
        safeString(follower.username, 50) ||
        "Someone";
      const followerAvatarUrl = safeString(follower.avatarUrl, 1000);

      await createNotification({
        userId: followingId,
        title: "New Follower!",
        body: `${followerName} started following you.`,
        type: NOTIFICATION_TYPE.SYSTEM,
        metadata: {
          userId: followerId,
          followerId,
          actorId: followerId,
          actorName: followerName,
          avatarUrl: followerAvatarUrl,
        },
      });
    },
);

exports.onChatMessageCreated = onDocumentCreated(
    "chat_rooms/{roomId}/messages/{messageId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const {roomId, messageId} = event.params;
      const senderId = safeString(data.senderId, 128);
      if (!senderId) return;

      const roomDoc = await db.collection("chat_rooms").doc(roomId).get();
      const room = roomDoc.data() || {};
      const participants = Array.isArray(room.participantIds) ?
        room.participantIds.map((id) => safeString(id, 128)) :
        [];

      const recipients = participants.filter((id) => id && id !== senderId);
      if (recipients.length === 0) return;

      const senderDoc = await db
          .collection("users_public")
          .doc(senderId)
          .get();
      const sender = senderDoc.data() || {};
      const senderName =
        safeString(sender.displayName, 80) ||
        safeString(sender.username, 50) ||
        "Someone";
      const senderAvatarUrl = safeString(sender.avatarUrl, 1000);

      const body = safeString(data.text, 500) ||
        (data.type === "image" ? "Photo" : "New message");

      await Promise.all(
          recipients.map((recipientId) => createNotification({
            userId: recipientId,
            title: `New message from ${senderName}`,
            body,
            type: NOTIFICATION_TYPE.CHAT,
            metadata: {
              roomId,
              messageId,
              senderId,
              senderName,
              otherParticipantId: senderId,
              avatarUrl: senderAvatarUrl,
            },
          })),
      );
    },
);

exports.onProductMappingContributionCreated = onDocumentCreated(
    "product_mapping_contributions/{contributionId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const productId = normalizedIdPart(data.productId || data.name);
      const name = safeString(data.name, 160).toLowerCase();
      const ingredientId = normalizedIdPart(data.ingredientId);
      const userId = safeString(data.userId, 128);

      if (!productId || !name || !ingredientId || !userId) {
        await event.data.ref.set({
          status: "rejected",
          moderationReason: "invalid_payload",
          reviewedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        return;
      }

      const contributionRef = event.data.ref;
      const productRef = db.collection("products").doc(productId);
      const agreementQuery = db.collection("product_mapping_contributions")
          .where("productId", "==", productId)
          .where("ingredientId", "==", ingredientId)
          .limit(25);

      const result = await db.runTransaction(async (transaction) => {
        const agreementSnapshot = await transaction.get(agreementQuery);
        const contributorIds = new Set();
        agreementSnapshot.docs.forEach((doc) => {
          const contribution = doc.data() || {};
          const contributionUserId = safeString(contribution.userId, 128);
          if (contributionUserId) contributorIds.add(contributionUserId);
        });
        contributorIds.add(userId);

        const contributorCount = contributorIds.size;
        const status = contributorCount >= 2 ? "accepted" : "pending";
        const moderationReason = status === "accepted" ?
          "community_confirmed" :
          "needs_independent_confirmation";

        transaction.set(contributionRef, {
          productId,
          name,
          ingredientId,
          status,
          moderationReason,
          contributorCount,
          reviewedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});

        if (status !== "accepted") {
          return {status, contributorCount};
        }

        transaction.set(productRef, {
          name,
          ingredientId,
          aliases: FieldValue.arrayUnion(name),
          contributorCount,
          provenanceSource: "product_mapping_contribution",
          provenanceKind: "community_confirmed",
          moderationStatus: "accepted",
          trustLevel: contributorCount >= 5 ? "trusted" : "growing",
          generated: false,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        return {status, contributorCount};
      });

      if (result.status !== "accepted") return;

      await createPendingRewardEvent({
        userId,
        type: "product_mapping",
        sourceId: event.params.contributionId,
        points: 25,
        metadata: {
          productId,
          ingredientId,
          trustLevel: result.contributorCount >= 5 ? "trusted" : "growing",
          moderationStatus: "accepted",
        },
      });
    },
);

exports.onIngredientPriceContributionCreated = onDocumentCreated(
    "ingredient_price_contributions/{contributionId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const contribution = normalizePriceContribution(data);
      const contributionRef = event.data.ref;
      const dailyRef = db.collection("price_contribution_user_daily").doc(
          [
            contribution.userId,
            priceDayId(new Date()),
          ].filter(Boolean).join("_"),
      );
      const fingerprintRef = db
          .collection("price_contribution_fingerprints")
          .doc(contribution.fingerprint || event.params.contributionId);
      const indexTargets = contribution.indexTargets || [];
      const indexRefs = indexTargets.map((target) =>
        db.collection("ingredient_price_index").doc(target.id),
      );
      const legacyDocId = ingredientPriceDocId({
        ingredientId: contribution.ingredientId,
        region: contribution.region,
        city: contribution.city,
      });
      const legacyRef = db.collection("ingredient_prices").doc(legacyDocId);

      const result = await db.runTransaction(async (transaction) => {
        const dailySnapshot = await transaction.get(dailyRef);
        const fingerprintSnapshot = await transaction.get(fingerprintRef);
        const indexSnapshots = [];
        for (const ref of indexRefs) {
          indexSnapshots.push(await transaction.get(ref));
        }
        const legacySnapshot = await transaction.get(legacyRef);

        const existingForModeration = indexSnapshots
            .filter((snapshot) => snapshot.exists)
            .map((snapshot) => snapshot.data() || {})
            .sort((a, b) =>
              Number(b.sampleCount || 0) - Number(a.sampleCount || 0),
            )[0] || null;
        const daily = dailySnapshot.exists ? dailySnapshot.data() || {} : {};
        const decision = moderatePriceContribution(contribution, {
          dailyCount: Number(daily.count || 0),
          duplicate: fingerprintSnapshot.exists,
          existingIndex: existingForModeration,
        });

        transaction.set(contributionRef, {
          status: decision.status,
          moderationReason: decision.reason,
          normalizedPrice: contribution.price,
          normalizedUnit: contribution.unit,
          regionKey: contribution.regionKey,
          cityKey: contribution.cityKey,
          storeType: contribution.storeType,
          fingerprint: contribution.fingerprint,
          indexDocIds: contribution.indexDocIds,
          reviewedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});

        if (decision.reason !== "invalid_payload") {
          transaction.set(dailyRef, {
            userId: contribution.userId,
            dayId: contribution.dayId,
            count: FieldValue.increment(1),
            updatedAt: FieldValue.serverTimestamp(),
          }, {merge: true});
        }

        if (
          decision.reason !== "invalid_payload" &&
          decision.reason !== "duplicate_submission"
        ) {
          transaction.set(fingerprintRef, {
            contributionId: event.params.contributionId,
            userId: contribution.userId,
            ingredientId: contribution.ingredientId,
            createdAt: FieldValue.serverTimestamp(),
          }, {merge: false});
        }

        if (!decision.indexable) {
          return decision;
        }

        for (let i = 0; i < indexRefs.length; i++) {
          const current = indexSnapshots[i].exists ?
            indexSnapshots[i].data() || {} :
            {};
          const aggregate = nextPriceAggregate(
              current,
              contribution,
              indexTargets[i],
          );
          const payload = {
            ...aggregate,
            updatedAt: FieldValue.serverTimestamp(),
            lastContributionId: event.params.contributionId,
          };
          transaction.set(indexRefs[i], payload, {merge: true});
        }

        if (indexRefs.length > 0) {
          const legacyCurrent = legacySnapshot.exists ?
            legacySnapshot.data() || {} :
            {};
          const legacyAggregate = nextPriceAggregate(
              legacyCurrent,
              contribution,
              {
                includeCity: Boolean(contribution.cityKey),
                includeStoreType: false,
              },
          );
          transaction.set(legacyRef, {
            ...legacyAggregate,
            updatedAt: FieldValue.serverTimestamp(),
            lastContributionId: event.params.contributionId,
            // Keep the previous recipe cost cache shape available.
            price: legacyAggregate.averagePrice,
          }, {merge: true});
        }

        return decision;
      });

      if (result.status === "accepted") {
        await createPendingRewardEvent({
          userId: contribution.userId,
          type: "ingredient_price",
          sourceId: event.params.contributionId,
          points: 10,
          metadata: {
            ingredientId: contribution.ingredientId,
            region: contribution.region,
            city: contribution.city,
            storeType: contribution.storeType,
          },
        });
      }
    },
);

/**
 * @param {string} recipeId Recipe document id.
 * @return {Promise<void>}
 */
async function updateRecipeRatingAggregate(recipeId) {
  const safeRecipeId = safeString(recipeId, 180);
  if (!safeRecipeId) return;

  const ratings = await db
      .collection("recipe_ratings")
      .where("recipeId", "==", safeRecipeId)
      .get();

  let ratingTotal = 0;
  ratings.docs.forEach((doc) => {
    const rating = Number((doc.data() || {}).rating || 0);
    if (Number.isFinite(rating)) {
      ratingTotal += rating;
    }
  });

  const ratingCount = ratings.size;
  const ratingAverage = ratingCount > 0 ? ratingTotal / ratingCount : 0;

  await db.collection("recipes").doc(safeRecipeId).set({
    ratingAverage,
    ratingCount,
    ratingTotal,
  }, {merge: true});
}

exports.onRecipeRatingWritten = onDocumentWritten(
    "recipe_ratings/{ratingId}",
    async (event) => {
      if (!event.data) return;

      const before = event.data.before.exists ?
        event.data.before.data() :
        null;
      const after = event.data.after.exists ?
        event.data.after.data() :
        null;

      const recipeIds = new Set([
        before && before.recipeId,
        after && after.recipeId,
      ].map((id) => safeString(id, 180)).filter(Boolean));

      await Promise.all(
          Array.from(recipeIds).map(updateRecipeRatingAggregate),
      );
    },
);

// LIKES
exports.onRecipeLikeCreated = onDocumentCreated("recipes/{recipeId}/likes/{userId}", async (event) => {
  const {recipeId, userId} = event.params;
  const recipeRef = db.collection("recipes").doc(recipeId);

  await recipeRef.update({
    likesCount: FieldValue.increment(1),
  });

  // Notify author
  const recipeDoc = await recipeRef.get();
  const recipe = recipeDoc.data() || {};
  const authorId = recipe.authorId;
  const recipeTitle = recipe.title || "your recipe";

  if (authorId && authorId !== userId) {
    const userDoc = await db.collection("users_public").doc(userId).get();
    const user = userDoc.data() || {};
    const userName = user.displayName || user.username || "Someone";
    const avatarUrl = safeString(user.avatarUrl, 1000);

    await createNotification({
      userId: authorId,
      title: "New Like!",
      body: `${userName} liked ${recipeTitle}`,
      type: NOTIFICATION_TYPE.SYSTEM,
      metadata: {
        recipeId,
        userId,
        likerId: userId,
        actorName: userName,
        avatarUrl,
      },
    });
  }
});

exports.onRecipeLikeDeleted = onDocumentDeleted("recipes/{recipeId}/likes/{userId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    likesCount: FieldValue.increment(-1),
  });
});

// SAVES
exports.onRecipeSaveCreated = onDocumentCreated("users/{userId}/saved_recipes/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    savesCount: FieldValue.increment(1),
  });
});

exports.onRecipeSaveDeleted = onDocumentDeleted("users/{userId}/saved_recipes/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    savesCount: FieldValue.increment(-1),
  });
});

// PLANS
exports.onRecipePlanCreated = onDocumentCreated("users/{userId}/cooking_plans/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    plansCount: FieldValue.increment(1),
  });
});

exports.onRecipePlanDeleted = onDocumentDeleted("users/{userId}/cooking_plans/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    plansCount: FieldValue.increment(-1),
  });
});

// COMMENTS
exports.onRecipeCommentCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}", async (event) => {
  const {recipeId} = event.params;
  const {userId} = event.data.data();
  const recipeRef = db.collection("recipes").doc(recipeId);

  await recipeRef.update({
    commentsCount: FieldValue.increment(1),
  });

  // Notify author
  const recipeDoc = await recipeRef.get();
  const recipe = recipeDoc.data() || {};
  const authorId = recipe.authorId;
  const recipeTitle = recipe.title || "your recipe";

  if (authorId && authorId !== userId) {
    const userDoc = await db.collection("users_public").doc(userId).get();
    const user = userDoc.data() || {};
    const userName = user.displayName || user.username || "Someone";
    const avatarUrl = safeString(user.avatarUrl, 1000);

    await createNotification({
      userId: authorId,
      title: "New Comment!",
      body: `${userName} commented on ${recipeTitle}`,
      type: NOTIFICATION_TYPE.SYSTEM,
      metadata: {
        recipeId,
        commentId: event.params.commentId,
        userId,
        actorName: userName,
        avatarUrl,
      },
    });
  }
});

exports.onRecipeCommentDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    commentsCount: FieldValue.increment(-1),
  });
});

// REPLIES
exports.onRecipeReplyCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}/replies/{replyId}", async (event) => {
  const {recipeId, commentId} = event.params;
  const {userId} = event.data.data();
  const commentRef = db.collection("recipes").doc(recipeId).collection("comments").doc(commentId);

  await commentRef.update({
    replyCount: FieldValue.increment(1),
  });

  // Notify original commenter
  const commentDoc = await commentRef.get();
  const comment = commentDoc.data() || {};
  const recipientId = comment.userId;

  if (recipientId && recipientId !== userId) {
    const userDoc = await db.collection("users_public").doc(userId).get();
    const user = userDoc.data() || {};
    const userName = user.displayName || user.username || "Someone";
    const avatarUrl = safeString(user.avatarUrl, 1000);

    await createNotification({
      userId: recipientId,
      title: "New Reply!",
      body: `${userName} replied to your comment`,
      type: NOTIFICATION_TYPE.SYSTEM,
      metadata: {
        recipeId,
        commentId,
        replyId: event.params.replyId,
        userId,
        actorName: userName,
        avatarUrl,
      },
    });
  }
});

exports.onRecipeReplyDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}/replies/{replyId}", async (event) => {
  const {recipeId, commentId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).update({
    replyCount: FieldValue.increment(-1),
  });
});

// COMMENT LIKES
exports.onCommentLikeCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).update({
    likesCount: FieldValue.increment(1),
    [`likes.${userId}`]: true,
  });
});

exports.onCommentLikeDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).update({
    likesCount: FieldValue.increment(-1),
    [`likes.${userId}`]: FieldValue.delete(),
  });
});

// REPLY LIKES
exports.onReplyLikeCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}/replies/{replyId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, replyId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).collection("replies").doc(replyId).update({
    likesCount: FieldValue.increment(1),
    [`likes.${userId}`]: true,
  });
});

exports.onReplyLikeDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}/replies/{replyId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, replyId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).collection("replies").doc(replyId).update({
    likesCount: FieldValue.increment(-1),
    [`likes.${userId}`]: FieldValue.delete(),
  });
});
