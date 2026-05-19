const {onRequest} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const {defineSecret} = require("firebase-functions/params");

const {GoogleGenerativeAI} = require("@google/generative-ai");
const {GoogleAIFileManager} = require("@google/generative-ai/server");

const axios = require("axios");
const cheerio = require("cheerio");
const ytdl = require("@distube/ytdl-core");
const fs = require("fs");
const path = require("path");
const os = require("os");

const geminiApiKey = defineSecret("GEMINI_API_KEY");

const MODEL_NAME = "gemini-2.5-flash-lite";
const INSUFFICIENT_REASON =
  "This video does not provide enough readable recipe evidence.";

const SYSTEM_PROMPT = `
You are a precision recipe parser for the BUMBU app.
Your goal is to extract a recipe from the provided video and/or text evidence.

CRITICAL RULES:
1. EVIDENCE ONLY: Use only the collected evidence from the source URL:
   accessible video/audio, transcript/captions, title, author,
   description/caption, visible page text, or recipe JSON-LD.
2. NO HALLUCINATION: Never invent ingredients, quantities, steps, cook times,
   temperatures, yields, or details that are not clearly present.
3. NO INTERNAL KNOWLEDGE: Do not "fill in the blanks" using your knowledge.
4. UNIFORM JSON: Return ONLY valid JSON. No markdown.
5. IF INSUFFICIENT: If ingredients and steps are not clearly present in the
   evidence, return:
   {
     "needsMoreContent": true,
     "reason": "This video does not provide enough readable recipe evidence."
   }
6. TIMESTAMPS: For videos, include "videoTimestamp" only when the evidence
   supports it. Do not invent timestamps.
7. LIGHTWEIGHT: Keep descriptions concise.

JSON SCHEMA:
{
  "needsMoreContent": false,
  "title": "",
  "description": "",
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
      "videoTimestamp": 0
    }
  ],
  "originalLanguage": "en",
  "tags": []
}
`;

/**
 * Builds the standard response for links without enough recipe evidence.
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
 * Extracts a JSON object from Gemini text output.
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
 * Checks whether Gemini returned a complete parsed recipe.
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
 * Reads public YouTube title/author metadata without downloading the video.
 * @param {string} url YouTube URL.
 * @return {Promise<Object>} oEmbed payload.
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
 * Downloads and uploads a video to the Gemini File API.
 * @param {string} url Video URL.
 * @param {string} tempVideoPath Temporary file path.
 * @param {GoogleAIFileManager} fileManager Gemini file manager.
 * @return {Promise<Object>} Uploaded file handle.
 */
async function uploadVideoForGemini(url, tempVideoPath, fileManager) {
  const stream = ytdl(url, {
    filter: "audioandvideo",
    quality: "lowest",
  });

  const writer = fs.createWriteStream(tempVideoPath);
  stream.pipe(writer);

  await new Promise((resolve, reject) => {
    writer.on("finish", resolve);
    writer.on("error", reject);
    stream.on("error", reject);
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
    throw new Error("Video processing failed");
  }

  return uploadedFile;
}

exports.scrapevideometadata = onRequest(
    {
      cors: true,
      timeoutSeconds: 300,
      memory: "2GiB",
      region: "asia-southeast2",
      secrets: [geminiApiKey],
    },
    async (req, res) => {
      const {url} = req.body;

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

      logger.info(`Starting recipe scrape for: ${url}`);

      const isYouTube = ytdl.validateURL(url);
      const tempVideoPath = path.join(os.tmpdir(), `vid_${Date.now()}.mp4`);

      let uploadedFile = null;

      try {
        let promptEvidence = `SOURCE URL: ${url}\n`;
        let hasReadableEvidence = false;
        let hasVideoEvidence = false;

        if (isYouTube) {
          logger.info("Platform: YouTube");

          try {
            const oEmbed = await fetchYouTubeOEmbed(url);
            if (oEmbed.title) {
              promptEvidence += `TITLE: ${oEmbed.title}\n`;
              hasReadableEvidence = true;
            }
            if (oEmbed.author_name) {
              promptEvidence += `AUTHOR: ${oEmbed.author_name}\n`;
              hasReadableEvidence = true;
            }
          } catch (oEmbedError) {
            logger.warn("YouTube oEmbed failed", {
              message: oEmbedError.message,
            });
          }

          try {
            const info = await ytdl.getInfo(url);

            if (info.videoDetails.title) {
              promptEvidence += `YTDL TITLE: ${info.videoDetails.title}\n`;
              hasReadableEvidence = true;
            }
            const authorName = info.videoDetails.author &&
              info.videoDetails.author.name;
            if (authorName) {
              promptEvidence += `YTDL AUTHOR: ${authorName}\n`;
              hasReadableEvidence = true;
            }
            if (info.videoDetails.description) {
              promptEvidence +=
                `DESCRIPTION: ${info.videoDetails.description}\n`;
              hasReadableEvidence = true;
            }

            logger.info("Downloading YouTube video as optional evidence.");
            uploadedFile = await uploadVideoForGemini(
                url,
                tempVideoPath,
                fileManager,
            );
            hasVideoEvidence = true;
            logger.info("Video ready for analysis.");
          } catch (ytdlError) {
            logger.warn("Optional YouTube ytdl extraction failed", {
              message: ytdlError.message,
            });
          }

          if (!hasVideoEvidence && !hasReadableEvidence) {
            return res.status(200).json(needsMoreContent());
          }
        } else {
          logger.info("Platform: Web/Generic");

          const response = await axios.get(url, {
            headers: {
              "User-Agent":
              "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
              "AppleWebKit/537.36 (KHTML, like Gecko) " +
              "Chrome/120.0.0.0 Safari/537.36",
              "Accept-Language": "en-US,en;q=0.9",
            },
            timeout: 10000,
          });

          const $ = cheerio.load(response.data);
          const pageTitle = $("title").text();
          const bodyText = $("body")
              .text()
              .replace(/\s+/g, " ")
              .trim()
              .substring(0, 5000);

          promptEvidence += `PAGE TITLE: ${pageTitle}\n`;
          promptEvidence += `CONTENT EXCERPT: ${bodyText}\n`;
          hasReadableEvidence = bodyText.length > 0 || pageTitle.length > 0;
        }

        if (!hasVideoEvidence && !hasReadableEvidence) {
          return res.status(200).json(needsMoreContent(
              "Link currently unavailable for parsing.",
          ));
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

        content.push({
          text: `${SYSTEM_PROMPT}\n\nEVIDENCE:\n${promptEvidence}`,
        });

        const result = await model.generateContent(content);

        const text = result.response.text();
        let recipeJson;
        try {
          recipeJson = JSON.parse(cleanGeminiJson(text));
        } catch (parseError) {
          logger.warn("Gemini JSON parse failed", {
            message: parseError.message,
          });
          recipeJson = needsMoreContent();
        }

        if (!hasRecipeResult(recipeJson) &&
            recipeJson.needsMoreContent !== true) {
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
                logger.error("File deletion failed", deleteError);
              });
        }

        if (fs.existsSync(tempVideoPath)) {
          fs.unlinkSync(tempVideoPath);
        }
      }
    },
);
