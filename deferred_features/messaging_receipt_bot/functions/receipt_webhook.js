const {onRequest} = require("firebase-functions/v2/https");
const crypto = require("crypto");
const {
  db,
  Timestamp,
  logger,
  safeString,
  safeNumber,
  verifyServerAuth,
} = require("./config");

/**
 * Validates Meta WhatsApp Webhook Subscription Challenge
 * Fails closed unless expectedToken is explicitly provided or configured.
 * @param {Object} query Express request query object
 * @param {string=} expectedToken Expected verify token
 * @return {string|null} The challenge string if valid, null otherwise
 */
function verifyWhatsAppChallenge(
    query,
    expectedToken = process.env.WHATSAPP_VERIFY_TOKEN || "",
) {
  if (!query || !expectedToken) return null;
  const mode = query["hub.mode"];
  const token = query["hub.verify_token"];
  const challenge = query["hub.challenge"];

  if (mode === "subscribe" && token === expectedToken && challenge) {
    return String(challenge);
  }
  return null;
}

/**
 * Verifies Meta WhatsApp X-Hub-Signature-256 HMAC header against raw request bytes.
 * @param {Buffer|string} rawBody Raw HTTP payload buffer or UTF-8 string
 * @param {string} signatureHeader X-Hub-Signature-256 header ("sha256=...")
 * @param {string=} appSecret WhatsApp App Secret
 * @return {boolean} True when signature is valid
 */
function verifyWhatsAppSignature(
    rawBody,
    signatureHeader,
    appSecret = process.env.WHATSAPP_APP_SECRET || "",
) {
  if (!appSecret || !signatureHeader || !rawBody) return false;
  const header = String(signatureHeader).trim();
  if (!header.startsWith("sha256=")) return false;

  const expectedHex = crypto
      .createHmac("sha256", appSecret)
      .update(rawBody)
      .digest("hex");
  const expectedBuf = Buffer.from(`sha256=${expectedHex}`, "utf8");
  const actualBuf = Buffer.from(header, "utf8");
  if (expectedBuf.length !== actualBuf.length) return false;
  return crypto.timingSafeEqual(expectedBuf, actualBuf);
}

/**
 * Verifies Telegram X-Telegram-Bot-Api-Secret-Token header.
 * @param {string} secretHeader Header value sent by Telegram
 * @param {string=} expectedSecret Configured Telegram webhook secret
 * @return {boolean} True when secret token matches
 */
function verifyTelegramSecret(
    secretHeader,
    expectedSecret = process.env.TELEGRAM_WEBHOOK_SECRET || "",
) {
  if (!expectedSecret || !secretHeader) return false;
  const expectedBuf = Buffer.from(String(expectedSecret), "utf8");
  const actualBuf = Buffer.from(String(secretHeader), "utf8");
  if (expectedBuf.length !== actualBuf.length) return false;
  return crypto.timingSafeEqual(expectedBuf, actualBuf);
}

/**
 * Extracts sender and media/text from WhatsApp Webhook payload
 * @param {Object} body Incoming webhook JSON
 * @return {Object|null}
 */
function extractWhatsAppMessage(body) {
  if (!body || !body.entry || !Array.isArray(body.entry)) return null;

  for (const entry of body.entry) {
    const changes = entry.changes;
    if (!Array.isArray(changes)) continue;

    for (const change of changes) {
      const value = change.value;
      if (!value || !Array.isArray(value.messages)) continue;

      for (const msg of value.messages) {
        const senderPhone = safeString(msg.from, 30);
        const messageId = safeString(msg.id, 100);
        const type = safeString(msg.type, 30);

        let text = "";
        let mediaId = null;
        let mimeType = "";

        if (type === "text" && msg.text) {
          text = safeString(msg.text.body, 1000);
        } else if (type === "image" && msg.image) {
          mediaId = safeString(msg.image.id, 100);
          mimeType = safeString(msg.image.mime_type, 100) || "image/jpeg";
          text = safeString(msg.image.caption, 1000);
        } else if (type === "document" && msg.document) {
          mediaId = safeString(msg.document.id, 100);
          mimeType = safeString(msg.document.mime_type, 100) || "application/pdf";
          text = safeString(msg.document.caption, 1000);
        }

        return {
          senderPhone,
          messageId,
          type,
          text,
          mediaId,
          mimeType,
        };
      }
    }
  }
  return null;
}

/**
 * Extracts sender and media/text from Telegram Webhook payload
 * @param {Object} body Incoming webhook JSON
 * @return {Object|null}
 */
function extractTelegramMessage(body) {
  if (!body || !body.message) return null;
  const msg = body.message;
  const chatId = msg.chat ? String(msg.chat.id) : "";
  const senderId = msg.from ? String(msg.from.id) : chatId;
  const messageId = msg.message_id ? String(msg.message_id) : "";
  const text = safeString(msg.text || msg.caption, 1000);

  let photoFileId = null;
  let documentFileId = null;
  let mimeType = "";

  if (Array.isArray(msg.photo) && msg.photo.length > 0) {
    const largestPhoto = msg.photo[msg.photo.length - 1];
    photoFileId = safeString(largestPhoto.file_id, 200);
    mimeType = "image/jpeg";
  } else if (msg.document) {
    documentFileId = safeString(msg.document.file_id, 200);
    mimeType = safeString(msg.document.mime_type, 100) || "application/pdf";
  }

  return {
    chatId,
    senderId,
    messageId,
    text,
    photoFileId,
    documentFileId,
    mimeType,
  };
}

/**
 * Parses linking command like "SLR-7821" or "LINK SLR-7821"
 * @param {string} text Input text
 * @return {string|null} Normalized 8-character code e.g. "SLR-7821"
 */
function parsePairingCommand(text) {
  if (!text) return null;
  const clean = String(text).toUpperCase().trim();
  const match = clean.match(/\b(SLR-[A-Z0-9]{4,6})\b/);
  return match ? match[1] : null;
}

/**
 * Sanitizes parsed grocery items
 * @param {Array} rawItems
 * @return {Array<Object>}
 */
function cleanIntakeItems(rawItems) {
  if (!Array.isArray(rawItems)) return [];
  const cleaned = [];

  for (const item of rawItems) {
    if (!item || typeof item !== "object") continue;
    const name = safeString(item.name, 120);
    if (!name) continue;

    const quantity = Math.max(0.01, safeNumber(item.quantity, 1.0));
    const unit = safeString(item.unit, 30) || "pcs";
    const price = Math.max(0, safeNumber(item.price, 0));
    const category = safeString(item.category, 60) || "Other";

    cleaned.push({
      name,
      quantity,
      unit,
      price,
      category,
    });
  }
  return cleaned;
}

/**
 * Builds structured receipt intake batch document
 * @param {Object} params
 * @return {Object}
 */
function buildReceiptIntakeBatch({
  householdId,
  senderId,
  channel,
  storeName,
  total,
  currency,
  items,
  sourceMediaUrl,
}) {
  const cleanedItems = cleanIntakeItems(items);
  const now = Timestamp.now();
  const id = `intake_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`;

  return {
    id,
    householdId: safeString(householdId, 128),
    senderId: safeString(senderId, 64),
    channel: safeString(channel, 32) || "generic",
    status: "pending_review",
    storeName: safeString(storeName, 120) || "Unknown Merchant",
    total: Math.max(0, safeNumber(total, 0)),
    currency: safeString(currency, 10) || "IDR",
    itemCount: cleanedItems.length,
    items: cleanedItems,
    sourceMediaUrl: safeString(sourceMediaUrl, 500) || null,
    createdAt: now,
    updatedAt: now,
  };
}

/**
 * HTTP Webhook Cloud Function entrypoint
 */
const receiptwebhook = onRequest(
    {cors: true, region: "us-central1"},
    async (req, res) => {
      try {
        const path = req.path || "";

        // 1. WhatsApp Webhook Verification Challenge (GET)
        if (req.method === "GET" && (path.includes("whatsapp") || path === "/")) {
          const challenge = verifyWhatsAppChallenge(req.query);
          if (challenge) {
            return res.status(200).send(challenge);
          }
          return res.status(403).send("Invalid verify token");
        }

        // 2. WhatsApp Webhook Payload (POST)
        if (req.method === "POST" && path.includes("whatsapp")) {
          if (process.env.FUNCTIONS_EMULATOR !== "true") {
            const rawPayload = req.rawBody || JSON.stringify(req.body || {});
            const validSig = verifyWhatsAppSignature(
                rawPayload,
                req.get("x-hub-signature-256"),
            );
            if (!validSig) {
              return res.status(401).json({error: "invalid_webhook_signature"});
            }
          }

          const parsed = extractWhatsAppMessage(req.body);
          if (!parsed) {
            return res.status(200).json({status: "ignored_no_message"});
          }

          const senderPhone = parsed.senderPhone;
          const pairingCode = parsePairingCommand(parsed.text);

          // Handle Pairing Code
          if (pairingCode) {
            const codeDoc = await db.collection("messaging_link_codes").doc(pairingCode).get();
            if (codeDoc.exists) {
              const codeData = codeDoc.data();
              const householdId = codeData.householdId;
              const userId = codeData.userId;

              await db.collection("messaging_links").doc(senderPhone).set({
                senderId: senderPhone,
                channel: "whatsapp",
                householdId,
                userId,
                linkedAt: Timestamp.now(),
              });

              return res.status(200).json({
                status: "paired",
                householdId,
                message: `Dapur Anda berhasil dihubungkan ke Slera (${householdId})! Silakan kirimkan foto struk belanja untuk mulai mencatat otomatis.`,
              });
            } else {
              return res.status(200).json({
                status: "invalid_code",
                message: "Kode tautan tidak ditemukan atau sudah kedaluwarsa. Buat kode baru dari menu Pengaturan Dapur Slera.",
              });
            }
          }

          // Check if sender is linked to a household
          const linkDoc = await db.collection("messaging_links").doc(senderPhone).get();
          if (!linkDoc.exists) {
            return res.status(200).json({
              status: "unlinked",
              message: "Nomor Anda belum terhubung ke dapur Slera. Silakan kirimkan kode tautan 6 digit dari aplikasi Slera (contoh: SLR-7821).",
            });
          }

          const linkData = linkDoc.data();
          const householdId = linkData.householdId;

          // If media exists, record receipt intake
          const batch = buildReceiptIntakeBatch({
            householdId,
            senderId: senderPhone,
            channel: "whatsapp",
            storeName: parsed.text ? parsed.text.split("\n")[0].substring(0, 50) : "WhatsApp Receipt",
            total: 0,
            currency: "IDR",
            items: [],
            sourceMediaUrl: parsed.mediaId ? `whatsapp_media://${parsed.mediaId}` : null,
          });

          await db
              .collection("households")
              .doc(householdId)
              .collection("receipt_inbox")
              .doc(batch.id)
              .set(batch);

          logger.info("WhatsApp receipt intake created", {batchId: batch.id, householdId});
          return res.status(200).json({status: "intake_created", batchId: batch.id});
        }

        // 3. Telegram Webhook Payload (POST)
        if (req.method === "POST" && path.includes("telegram")) {
          if (process.env.FUNCTIONS_EMULATOR !== "true") {
            const validSecret = verifyTelegramSecret(
                req.get("x-telegram-bot-api-secret-token"),
            );
            if (!validSecret) {
              return res.status(401).json({error: "invalid_telegram_secret"});
            }
          }

          const parsed = extractTelegramMessage(req.body);
          if (!parsed) {
            return res.status(200).json({status: "ignored_no_message"});
          }

          const senderId = parsed.senderId;
          const pairingCode = parsePairingCommand(parsed.text);

          if (pairingCode) {
            const codeDoc = await db.collection("messaging_link_codes").doc(pairingCode).get();
            if (codeDoc.exists) {
              const codeData = codeDoc.data();
              const householdId = codeData.householdId;
              const userId = codeData.userId;

              await db.collection("messaging_links").doc(`tg_${senderId}`).set({
                senderId: `tg_${senderId}`,
                channel: "telegram",
                householdId,
                userId,
                linkedAt: Timestamp.now(),
              });

              return res.status(200).json({
                status: "paired",
                householdId,
                message: `Dapur Anda berhasil dihubungkan ke Slera via Telegram! Kirimkan foto struk belanja untuk mencatat otomatis.`,
              });
            }
          }

          const linkDoc = await db.collection("messaging_links").doc(`tg_${senderId}`).get();
          if (!linkDoc.exists) {
            return res.status(200).json({
              status: "unlinked",
              message: "Akun Telegram Anda belum terhubung. Kirimkan kode tautan dapur dari Slera (contoh: SLR-7821).",
            });
          }

          const linkData = linkDoc.data();
          const householdId = linkData.householdId;

          const batch = buildReceiptIntakeBatch({
            householdId,
            senderId: `tg_${senderId}`,
            channel: "telegram",
            storeName: parsed.text ? parsed.text.split("\n")[0].substring(0, 50) : "Telegram Receipt",
            total: 0,
            currency: "IDR",
            items: [],
            sourceMediaUrl: parsed.photoFileId ? `telegram_media://${parsed.photoFileId}` : null,
          });

          await db
              .collection("households")
              .doc(householdId)
              .collection("receipt_inbox")
              .doc(batch.id)
              .set(batch);

          return res.status(200).json({status: "intake_created", batchId: batch.id});
        }

        // 4. Direct / API Ingestion (POST) - requires authenticated household member
        if (req.method === "POST" && (path.includes("ingest") || path === "/")) {
          const user = await verifyServerAuth(req, false);
          if (!user) {
            return res.status(401).json({error: "unauthenticated"});
          }

          const body = req.body || {};
          const householdId = safeString(body.householdId, 128);
          if (!householdId) {
            return res.status(400).json({error: "householdId_required"});
          }

          if (householdId !== `private_${user.uid}`) {
            const householdDoc = await db.collection("households").doc(householdId).get();
            const householdData = householdDoc.data() || {};
            const memberIds = Array.isArray(householdData.memberIds) ?
              householdData.memberIds :
              [];
            if (!householdDoc.exists || !memberIds.includes(user.uid)) {
              return res.status(403).json({error: "forbidden"});
            }
          }

          const batch = buildReceiptIntakeBatch({
            householdId,
            senderId: user.uid,
            channel: safeString(body.channel, 32) || "api",
            storeName: body.storeName,
            total: body.total,
            currency: body.currency,
            items: body.items,
            sourceMediaUrl: body.sourceMediaUrl,
          });

          await db
              .collection("households")
              .doc(householdId)
              .collection("receipt_inbox")
              .doc(batch.id)
              .set(batch);

          return res.status(201).json({status: "created", batch});
        }

        return res.status(404).send("Not Found");
      } catch (error) {
        logger.error("Error in receiptwebhook", error);
        return res.status(500).json({error: "internal_error", message: error.message});
      }
    },
);

module.exports = {
  receiptwebhook,
  verifyWhatsAppChallenge,
  verifyWhatsAppSignature,
  verifyTelegramSecret,
  extractWhatsAppMessage,
  extractTelegramMessage,
  parsePairingCommand,
  cleanIntakeItems,
  buildReceiptIntakeBatch,
};
