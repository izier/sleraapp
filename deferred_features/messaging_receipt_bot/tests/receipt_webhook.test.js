const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const {describe, it} = require("node:test");
const {
  verifyWhatsAppChallenge,
  verifyWhatsAppSignature,
  verifyTelegramSecret,
  extractWhatsAppMessage,
  extractTelegramMessage,
  parsePairingCommand,
  cleanIntakeItems,
  buildReceiptIntakeBatch,
} = require("../src/receipt_webhook");

describe("Receipt Ingestion Webhook Pipeline Tests", () => {
  describe("verifyWhatsAppChallenge", () => {
    it("returns challenge string when token and mode match", () => {
      const query = {
        "hub.mode": "subscribe",
        "hub.verify_token": "slera_receipt_webhook_token",
        "hub.challenge": "1158201292",
      };
      const result = verifyWhatsAppChallenge(query, "slera_receipt_webhook_token");
      assert.equal(result, "1158201292");
    });

    it("returns null when verify token is incorrect", () => {
      const query = {
        "hub.mode": "subscribe",
        "hub.verify_token": "wrong_token",
        "hub.challenge": "1158201292",
      };
      const result = verifyWhatsAppChallenge(query, "slera_receipt_webhook_token");
      assert.equal(result, null);
    });

    it("returns null for non-subscribe mode, empty query, or missing token", () => {
      assert.equal(verifyWhatsAppChallenge(null, "secret"), null);
      assert.equal(verifyWhatsAppChallenge({"hub.mode": "other"}, "secret"), null);
      assert.equal(
          verifyWhatsAppChallenge({
            "hub.mode": "subscribe",
            "hub.verify_token": "slera_receipt_webhook_token",
            "hub.challenge": "1158201292",
          }, ""),
          null,
      );
    });
  });

  describe("webhook authentication helpers", () => {
    it("verifies valid WhatsApp X-Hub-Signature-256 and rejects tampered payloads", () => {
      const payload = JSON.stringify({entry: []});
      const secret = "wa_app_secret_123";
      const sig = `sha256=${crypto.createHmac("sha256", secret).update(payload).digest("hex")}`;

      assert.equal(verifyWhatsAppSignature(payload, sig, secret), true);
      assert.equal(verifyWhatsAppSignature(payload, "sha256=deadbeef", secret), false);
      assert.equal(verifyWhatsAppSignature(payload, sig, ""), false);
    });

    it("verifies Telegram secret token fail-closed", () => {
      assert.equal(verifyTelegramSecret("tg_secret_1", "tg_secret_1"), true);
      assert.equal(verifyTelegramSecret("wrong", "tg_secret_1"), false);
      assert.equal(verifyTelegramSecret("tg_secret_1", ""), false);
    });
  });

  describe("extractWhatsAppMessage", () => {
    it("extracts image message and media ID correctly", () => {
      const mockPayload = {
        entry: [
          {
            changes: [
              {
                value: {
                  messages: [
                    {
                      from: "628123456789",
                      id: "wamid.ABGG123",
                      type: "image",
                      image: {
                        id: "media_img_9981",
                        mime_type: "image/jpeg",
                        caption: "Struk belanja Super Indo",
                      },
                    },
                  ],
                },
              },
            ],
          },
        ],
      };

      const extracted = extractWhatsAppMessage(mockPayload);
      assert.ok(extracted);
      assert.equal(extracted.senderPhone, "628123456789");
      assert.equal(extracted.mediaId, "media_img_9981");
      assert.equal(extracted.type, "image");
      assert.equal(extracted.text, "Struk belanja Super Indo");
    });

    it("extracts text message when user sends pairing code", () => {
      const mockPayload = {
        entry: [
          {
            changes: [
              {
                value: {
                  messages: [
                    {
                      from: "628123456789",
                      id: "wamid.TEXT123",
                      type: "text",
                      text: {
                        body: "SLR-7821",
                      },
                    },
                  ],
                },
              },
            ],
          },
        ],
      };

      const extracted = extractWhatsAppMessage(mockPayload);
      assert.ok(extracted);
      assert.equal(extracted.senderPhone, "628123456789");
      assert.equal(extracted.type, "text");
      assert.equal(extracted.text, "SLR-7821");
    });
  });

  describe("extractTelegramMessage", () => {
    it("extracts largest photo file ID and chat ID", () => {
      const mockPayload = {
        message: {
          message_id: 1024,
          chat: {id: 987654321},
          from: {id: 987654321, username: "cooker"},
          photo: [
            {file_id: "thumb_1", width: 100, height: 100},
            {file_id: "large_photo_file_id", width: 1280, height: 1920},
          ],
          caption: "Receipt from Alfamart",
        },
      };

      const extracted = extractTelegramMessage(mockPayload);
      assert.ok(extracted);
      assert.equal(extracted.chatId, "987654321");
      assert.equal(extracted.photoFileId, "large_photo_file_id");
      assert.equal(extracted.text, "Receipt from Alfamart");
    });
  });

  describe("parsePairingCommand", () => {
    it("parses valid Slera link codes case-insensitively", () => {
      assert.equal(parsePairingCommand("SLR-7821"), "SLR-7821");
      assert.equal(parsePairingCommand("slr-7821"), "SLR-7821");
      assert.equal(parsePairingCommand("Halo slera, hubungkan dapur: SLR-ABCD"), "SLR-ABCD");
      assert.equal(parsePairingCommand("LINK SLR-9988X"), "SLR-9988X");
    });

    it("returns null for text without valid link code", () => {
      assert.equal(parsePairingCommand("Halo Slera apa kabar"), null);
      assert.equal(parsePairingCommand("ABC-1234"), null);
      assert.equal(parsePairingCommand(""), null);
      assert.equal(parsePairingCommand(null), null);
    });
  });

  describe("cleanIntakeItems & buildReceiptIntakeBatch", () => {
    it("cleans and clamps item arrays correctly", () => {
      const raw = [
        {name: "  Bayam Hijau  ", quantity: 2, unit: " ikat ", price: 4500, category: "Produce"},
        {name: "", quantity: 1, unit: "kg"}, // Empty name should be omitted
        {name: "Dada Ayam", quantity: -5, unit: "kg", price: -100, category: "Meat"}, // Negative values clamped
      ];

      const cleaned = cleanIntakeItems(raw);
      assert.equal(cleaned.length, 2);
      assert.equal(cleaned[0].name, "Bayam Hijau");
      assert.equal(cleaned[0].quantity, 2);
      assert.equal(cleaned[0].unit, "ikat");
      assert.equal(cleaned[0].price, 4500);

      assert.equal(cleaned[1].name, "Dada Ayam");
      assert.equal(cleaned[1].quantity, 0.01);
      assert.equal(cleaned[1].price, 0);
    });

    it("builds a complete intake batch document", () => {
      const batch = buildReceiptIntakeBatch({
        householdId: "h_test_123",
        senderId: "+628111222333",
        channel: "whatsapp",
        storeName: "Super Indo",
        total: 125000,
        currency: "IDR",
        items: [
          {name: "Beras", quantity: 5, unit: "kg", price: 75000},
          {name: "Telur", quantity: 10, unit: "butir", price: 28000},
        ],
        sourceMediaUrl: "whatsapp_media://12345",
      });

      assert.ok(batch.id.startsWith("intake_"));
      assert.equal(batch.householdId, "h_test_123");
      assert.equal(batch.status, "pending_review");
      assert.equal(batch.storeName, "Super Indo");
      assert.equal(batch.total, 125000);
      assert.equal(batch.itemCount, 2);
      assert.equal(batch.sourceMediaUrl, "whatsapp_media://12345");
    });
  });
});
