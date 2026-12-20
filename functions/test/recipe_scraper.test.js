const {describe, it} = require("node:test");
const assert = require("node:assert/strict");
const {
  executeSchemaOnlyScrape,
  isSchemaRecipeType,
  findRecipeJsonLd,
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
  normalizeStepClips,
  normalizeCachedRecipePayload,
  normalizeAndRefreshCacheHit,
  buildParsedCachePayload,
  stripDualUnitPrefix,
  fetchYouTubeMetadataHtmlFallback,
  dedupeCanonicalImageUrls,
  extractRecipeItems,
  hasRecipeResult,
} = require("../src/video");
const {cleanRecipeSteps} = require("../src/config");

describe("Schema.org Recipe Parser Unit Tests", () => {
  it("findRecipeJsonLd detects root Recipe @type", () => {
    const list = [
      {"@context": "https://schema.org", "@type": "WebSite"},
      {
        "@context": "https://schema.org",
        "@type": "Recipe",
        "name": "Soto Ayam",
      },
    ];
    const found = findRecipeJsonLd(list);
    assert.ok(found);
    assert.equal(found.name, "Soto Ayam");
  });

  it("findRecipeJsonLd detects nested @graph Recipe", () => {
    const list = [
      {
        "@context": "https://schema.org",
        "@graph": [
          {"@type": "Organization", "name": "Cooking Org"},
          {"@type": "Recipe", "name": "Rendang Sapi"},
        ],
      },
    ];
    const found = findRecipeJsonLd(list);
    assert.ok(found);
    assert.equal(found.name, "Rendang Sapi");
  });

  it("parseStructuredIngredientLine handles gram, gr, and g correctly", () => {
    const parsedGr = parseStructuredIngredientLine("500 gr dada ayam");
    assert.ok(parsedGr);
    assert.equal(parsedGr.quantity, 500);
    assert.equal(parsedGr.unit, "gr");
    assert.equal(parsedGr.name, "dada ayam");
    assert.equal(parsedGr.ingredientId, "dada_ayam");

    const parsedG = parseStructuredIngredientLine("250 g tepung terigu");
    assert.ok(parsedG);
    assert.equal(parsedG.quantity, 250);
    assert.equal(parsedG.unit, "g");
    assert.equal(parsedG.name, "tepung terigu");

    const parsedGram = parseStructuredIngredientLine("100 gram gula");
    assert.ok(parsedGram);
    assert.equal(parsedGram.quantity, 100);
    assert.equal(parsedGram.unit, "gram");
    assert.equal(parsedGram.name, "gula");
  });

  it("parseStructuredIngredientLine handles secukupnya and fractions", () => {
    const secukupnya = parseStructuredIngredientLine("Secukupnya minyak goreng");
    assert.ok(secukupnya);
    assert.equal(secukupnya.quantity, 0.0);
    assert.equal(secukupnya.unit, "secukupnya");
    assert.equal(secukupnya.name, "minyak goreng");

    const fraction = parseStructuredIngredientLine("1/2 sdt garam");
    assert.ok(fraction);
    assert.equal(fraction.quantity, 0.5);
    assert.equal(fraction.unit, "sdt");
    assert.equal(fraction.name, "garam");
  });

  it("extractTimersFromText extracts minutes, hours, and seconds", () => {
    assert.deepEqual(extractTimersFromText("Diamkan selama 30 menit"), [1800]);
    assert.deepEqual(extractTimersFromText("Rebus 2 jam lalu tiriskan"), [7200]);
    assert.deepEqual(extractTimersFromText("Tunggu 45 detik"), [45]);
  });

  it("parseSchemaOrgRecipe builds complete Slera recipe model", () => {
    const mockCookpadRecipe = {
      "@context": "https://schema.org",
      "@type": "Recipe",
      "name": "Ayam Goreng Bawang Putih",
      "image": "https://example.com/ayam.jpg",
      "recipeYield": "4 orang",
      "description": "Ayam goreng renyah bumbu marinasi.",
      "author": {"@type": "Person", "name": "Lina"},
      "recipeIngredient": [
        "500 gr dada ayam",
        "4 siung bawang putih cincang",
        "1 sdt garam",
      ],
      "recipeInstructions": [
        {
          "@type": "HowToStep",
          "text": "Campur semua bumbu dan diamkan 30 menit.",
          "image": ["https://example.com/step1.jpg"],
        },
        {
          "@type": "HowToStep",
          "text": "Goreng hingga matang dan sajikan.",
        },
      ],
      "recipeCuisine": "Indonesia",
    };

    const parsed = parseSchemaOrgRecipe(
        mockCookpadRecipe,
        "https://cookpad.com/id/resep/26638648",
        "Page Title",
    );

    assert.ok(parsed);
    assert.equal(parsed.needsMoreContent, false);
    assert.equal(parsed.title, "Ayam Goreng Bawang Putih");
    assert.equal(parsed.sourceAuthor, "Lina");
    assert.equal(parsed.servings, 4);
    assert.equal(parsed.originalLanguage, "id");
    assert.equal(parsed.ingredients.length, 3);
    assert.equal(parsed.steps.length, 2);
    assert.deepEqual(parsed.steps[0].timers, [1800]);
    assert.deepEqual(parsed.steps[0].imageUrls, ["https://example.com/step1.jpg"]);
  });

  it("isVideoSocialUrl and extractYouTubeVideoId detect social and video platforms", () => {
    assert.equal(
        extractYouTubeVideoId("https://www.youtube.com/shorts/dQw4w9WgXcQ?feature=share"),
        "dQw4w9WgXcQ",
    );
    assert.equal(
        extractYouTubeVideoId("https://youtu.be/dQw4w9WgXcQ?si=abc"),
        "dQw4w9WgXcQ",
    );
    assert.equal(isVideoSocialUrl("https://vt.tiktok.com/ZS12345/"), true);
    assert.equal(isVideoSocialUrl("https://www.instagram.com/reel/C12345/"), true);
    assert.equal(isVideoSocialUrl("https://www.facebook.com/share/r/12345/"), true);
    assert.equal(isVideoSocialUrl("https://x.com/chef/status/12345"), true);
    assert.equal(isVideoSocialUrl("https://www.reddit.com/r/GifRecipes/comments/abc/dish/"), true);
    assert.equal(isVideoSocialUrl("https://redd.it/abc123"), true);
    assert.equal(isVideoSocialUrl("https://pin.it/xyz123"), true);
    assert.equal(isVideoSocialUrl("https://vimeo.com/123456"), true);
    assert.equal(isVideoSocialUrl("https://cookpad.com/id/resep/123"), false);
  });

  it("isPlayableVideoStreamUrl accepts YouTube and direct video streams, rejects HTML social pages", () => {
    assert.equal(
        isPlayableVideoStreamUrl("https://www.youtube.com/watch?v=dQw4w9WgXcQ"),
        true,
    );
    assert.equal(
        isPlayableVideoStreamUrl("https://video.twimg.com/ext_tw_video/123/pu/vid/clip.mp4"),
        true,
    );
    assert.equal(
        isPlayableVideoStreamUrl("https://v.redd.it/abc123/DASH_720.mp4?source=fallback"),
        true,
    );
    assert.equal(
        isPlayableVideoStreamUrl("https://www.instagram.com/reel/C12345/"),
        false,
    );
    assert.equal(
        isPlayableVideoStreamUrl("https://www.tiktok.com/@chef/video/12345"),
        false,
    );
  });

  it("parseInstagramEmbedHtml extracts full caption, author, and video_url", () => {
    const html = `
      <html>
        <body>
          <a class="CaptionUsername">chef_ig</a>
          <div class="Caption">
            <a class="CaptionUsername">chef_ig</a>
            Honey Garlic Salmon<br/>200g salmon<br/>2 tbsp honey<br/>Pan sear 4 mins.
            <div class="CaptionComments">View all 10 comments</div>
          </div>
          <script>
            {"video_url":"https:\\/\\/scontent.cdninstagram.com\\/v\\/salmon.mp4","display_url":"https:\\/\\/scontent.cdninstagram.com\\/v\\/salmon.jpg"}
          </script>
        </body>
      </html>
    `;
    const parsed = parseInstagramEmbedHtml(html);
    assert.equal(parsed.author, "chef_ig");
    assert.ok(parsed.caption.includes("200g salmon"));
    assert.ok(!parsed.caption.includes("View all 10 comments"));
    assert.equal(parsed.videoUrl, "https://scontent.cdninstagram.com/v/salmon.mp4");
  });

  it("parseInstagramEmbedHtml unescapes contextJSON and filters login boilerplate", () => {
    const html = `
      <html>
        <head>
          <meta property="og:description" content="Create an account or log in to Instagram - Share what you're into." />
        </head>
        <body>
          <script>
            s.handle({"contextJSON":"{\\"gql_data\\":{\\"shortcode_media\\":{\\"owner\\":{\\"username\\":\\"reel_chef\\"},\\"video_url\\":\\"https:\\\\\\/\\\\\\/scontent.cdninstagram.com\\\\\\/v\\\\\\/reel.mp4\\",\\"display_url\\":\\"https:\\\\\\/\\\\\\/scontent.cdninstagram.com\\\\\\/v\\\\\\/thumb.jpg\\",\\"edge_media_to_caption\\":{\\"edges\\":[{\\"node\\":{\\"text\\":\\"Garlic Pasta: 200g spaghetti, 4 cloves garlic. Boil and toss.\\"}}]}}}}"});
          </script>
        </body>
      </html>
    `;
    const parsed = parseInstagramEmbedHtml(html);
    assert.equal(parsed.author, "reel_chef");
    assert.equal(parsed.videoUrl, "https://scontent.cdninstagram.com/v/reel.mp4");
    assert.ok(parsed.caption.includes("200g spaghetti"));
    assert.ok(!parsed.caption.includes("Create an account"));
  });

  it("parseTwitterApiPayload extracts tweet text, author, and MP4 stream", () => {
    const parsed = parseTwitterApiPayload({
      tweet: {
        text: "Spicy Ramen:\n1 pack noodles\n1 egg\nBoil 3 minutes.",
        author: {name: "Ramen Chef"},
        media: {
          videos: [
            {
              url: "https://video.twimg.com/ramen.mp4",
              thumbnail_url: "https://pbs.twimg.com/ramen.jpg",
            },
          ],
        },
      },
    });
    assert.equal(parsed.author, "Ramen Chef");
    assert.ok(parsed.caption.includes("1 pack noodles"));
    assert.equal(parsed.videoUrl, "https://video.twimg.com/ramen.mp4");
  });

  it("parseFacebookHtml extracts Relay message text and HD playable_url", () => {
    const html = `
      <html>
        <body>
          <script>
            {"owner":{"name":"Dapur Ibu"},"message":{"text":"Ayam Kecap:\\n500g ayam\\n3 sdm kecap manis"},"playable_url_quality_hd":"https:\\/\\/video.fbcdn.net\\/ayam_hd.mp4"}
          </script>
        </body>
      </html>
    `;
    const parsed = parseFacebookHtml(html);
    assert.equal(parsed.author, "Dapur Ibu");
    assert.ok(parsed.caption.includes("500g ayam"));
    assert.equal(parsed.videoUrl, "https://video.fbcdn.net/ayam_hd.mp4");
  });

  it("parseRedditListingJson extracts reddit_video fallback_url and OP recipe reply", () => {
    const listing = [
      {
        data: {
          children: [
            {
              data: {
                title: "Crispy Fried Tofu",
                author: "tofu_chef",
                selftext: "",
                secure_media: {
                  reddit_video: {
                    fallback_url: "https://v.redd.it/xyz/DASH_720.mp4?source=fallback",
                  },
                },
              },
            },
          ],
        },
      },
      {
        data: {
          children: [
            {
              data: {
                author: "AutoModerator",
                body: "Reply with your recipe",
                replies: {
                  data: {
                    children: [
                      {
                        data: {
                          author: "tofu_chef",
                          body: "300g firm tofu, 2 tbsp cornstarch. Fry for 6 minutes.",
                        },
                      },
                    ],
                  },
                },
              },
            },
          ],
        },
      },
    ];
    const parsed = parseRedditListingJson(listing);
    assert.ok(parsed);
    assert.equal(parsed.title, "Crispy Fried Tofu");
    assert.equal(parsed.author, "tofu_chef");
    assert.equal(parsed.videoUrl, "https://v.redd.it/xyz/DASH_720.mp4?source=fallback");
    assert.ok(parsed.evidence.includes("300g firm tofu"));
  });

  it("extractYoutubeTranscriptPackageText preserves timestamps in ms and seconds", () => {
    const msText = extractYoutubeTranscriptPackageText({
      status: "fulfilled",
      value: [
        {text: "Heat the wok", offset: 12000, duration: 3200},
        {text: "Add beaten eggs", offset: 25400, duration: 2800},
      ],
    });
    assert.equal(msText, "[12s] Heat the wok\n[25s] Add beaten eggs");

    const secText = extractYoutubeTranscriptPackageText({
      status: "fulfilled",
      value: [
        {text: "Add garlic", offset: 8.4, duration: 2.5},
        {text: "Stir fry rice", offset: 19.2, duration: 3.1},
      ],
    });
    assert.equal(secText, "[8s] Add garlic\n[19s] Stir fry rice");
  });

  it("normalizeStepClips and cleanRecipeSteps preserve valid clip bounds", () => {
    const normalized = normalizeStepClips([
      {instruction: "Prep", videoTimestamp: 0},
      {instruction: "Fry", videoTimestamp: 15},
      {instruction: "Simmer", videoTimestamp: 40, videoEndTimestamp: 65},
      {instruction: "Invalid end", videoTimestamp: 80, videoEndTimestamp: 70},
    ]);
    assert.equal(normalized[0].videoTimestamp, 0);
    assert.equal(normalized[0].videoEndTimestamp, 15);
    assert.equal(normalized[1].videoTimestamp, 15);
    assert.equal(normalized[1].videoEndTimestamp, 40);
    assert.equal(normalized[2].videoEndTimestamp, 65);
    assert.equal(normalized[3].videoEndTimestamp, null);

    const cleaned = cleanRecipeSteps(normalized);
    assert.equal(cleaned[0].videoTimestamp, 0);
    assert.equal(cleaned[0].videoEndTimestamp, 15);
    assert.equal(cleaned[2].videoTimestamp, 40);
    assert.equal(cleaned[2].videoEndTimestamp, 65);
    assert.equal(cleaned[3].videoEndTimestamp, null);
  });

  it("extractYouTubeVideoId handles arbitrary query param ordering, live, and mobile URLs", () => {
    assert.equal(
        extractYouTubeVideoId("https://www.youtube.com/watch?feature=shared&v=dQw4w9WgXcQ&t=12"),
        "dQw4w9WgXcQ",
    );
    assert.equal(
        extractYouTubeVideoId("https://m.youtube.com/live/AbCdEf12345?si=test"),
        "AbCdEf12345",
    );
    assert.equal(
        isYouTubeUrl("https://www.youtube.com/watch?app=desktop&v=dQw4w9WgXcQ"),
        true,
    );
  });

  it("unwrapLoginRedirectUrl recovers canonical social URLs from login redirect walls", () => {
    assert.equal(
        unwrapLoginRedirectUrl(
            "https://www.instagram.com/accounts/login/?next=%2Freel%2FC888XYZ%2F",
        ),
        "https://www.instagram.com/reel/C888XYZ/",
    );
    assert.equal(
        unwrapLoginRedirectUrl(
            "https://www.facebook.com/login/?next=https%3A%2F%2Fwww.facebook.com%2Freel%2F987654321",
        ),
        "https://www.facebook.com/reel/987654321",
    );
    assert.equal(
        unwrapLoginRedirectUrl("https://www.tiktok.com/@chef/video/12345"),
        "https://www.tiktok.com/@chef/video/12345",
    );
  });

  it("findDirectVideoUrls filters out thumbnails and HTML pages while ranking MP4 streams", () => {
    const urls = findDirectVideoUrls({
      sourceUrl: "https://www.tiktok.com/@chef/video/7400001",
      thumbnailUrl: "https://pbs.twimg.com/ext_tw_video_thumb/123/img.jpg",
      cover: "https://cdn.example.com/video_cover.webp",
      play: "https://v16.tiktokcdn.com/video/media/play/7400001.mp4",
      hdplay: "https://v16.tiktokcdn.com/video/media/hdplay/7400001.mp4",
      hls: "https://cdn.example.com/master.m3u8",
    });
    assert.deepEqual(urls, [
      "https://v16.tiktokcdn.com/video/media/play/7400001.mp4",
      "https://v16.tiktokcdn.com/video/media/hdplay/7400001.mp4",
    ]);
    assert.equal(
        findDirectVideoUrl({
          thumbnailUrl: "https://pbs.twimg.com/ext_tw_video_thumb/123/img.jpg",
          permalink: "https://www.tiktok.com/@chef/video/7400001",
        }),
        "",
    );
  });

  it("hasCompleteTextRecipeEvidence does not treat teaser video captions as complete recipes", () => {
    assert.equal(
        hasCompleteTextRecipeEvidence(
            "SOURCE URL: https://www.tiktok.com/@chef/video/123\n" +
            "PROXY CAPTION: Easy 5 minute crispy fried rice recipe! Watch until the end #recipe #goreng",
        ),
        false,
    );
    assert.equal(
        hasCompleteTextRecipeEvidence(
            "Ingredients:\n500 g chicken breast\n3 cloves garlic\n2 tbsp soy sauce\n1 tsp pepper\n\n" +
            "Instructions:\n1. Chop the chicken and mince the garlic.\n" +
            "2. Heat oil in a pan and fry the garlic until fragrant.\n" +
            "3. Stir fry the chicken with soy sauce and pepper for 6 minutes until cooked through and serve warm.",
        ),
        true,
    );
  });

  it("parseSubtitleTextToTranscript converts WebVTT and SRT subtitles into timestamped lines", () => {
    const vtt = [
      "WEBVTT",
      "",
      "00:00:04.200 --> 00:00:07.500",
      "First, heat two tablespoons of oil.",
      "",
      "00:01:05.000 --> 00:01:10.000",
      "<i>Add 200g chicken and stir fry.</i>",
    ].join("\n");
    assert.equal(
        parseSubtitleTextToTranscript(vtt),
        "[4s] First, heat two tablespoons of oil.\n[65s] Add 200g chicken and stir fry.",
    );
  });

  it("parseTikTokHtml extracts hydration video streams, subtitles, and photo carousels", () => {
    const html = `
      <html><body>
        <script id="__UNIVERSAL_DATA_FOR_REHYDRATION__" type="application/json">
          {
            "__DEFAULT_SCOPE__": {
              "webapp.video-detail": {
                "itemInfo": {
                  "itemStruct": {
                    "desc": "Swipe for full Nasi Uduk recipe!",
                    "author": {"nickname": "Chef TikTok"},
                    "video": {
                      "playAddr": "https://v16.tiktokcdn.com/clip.mp4",
                      "subtitleInfos": [
                        {"LanguageCodeName": "ind-ID", "Url": "https://v16.tiktokcdn.com/sub.vtt"}
                      ]
                    },
                    "imagePost": {
                      "images": [
                        {"imageURL": {"urlList": ["https://p16.tiktokcdn.com/slide1.jpg"]}},
                        {"imageURL": {"urlList": ["https://p16.tiktokcdn.com/slide2.jpg"]}}
                      ]
                    }
                  }
                }
              }
            }
          }
        </script>
      </body></html>
    `;
    const parsed = parseTikTokHtml(html);
    assert.equal(parsed.author, "Chef TikTok");
    assert.equal(parsed.videoUrl, "https://v16.tiktokcdn.com/clip.mp4");
    assert.equal(parsed.subtitleUrls.length, 1);
    assert.deepEqual(parsed.carouselImages, [
      "https://p16.tiktokcdn.com/slide1.jpg",
      "https://p16.tiktokcdn.com/slide2.jpg",
    ]);
  });

  it("parsePinterestHtml extracts progressive MP4 video, rich recipe ingredients, and outbound blog link", () => {
    const html = `
      <html><body>
        <script id="__PWS_DATA__" type="application/json">
          {
            "props": {
              "pin": {
                "link": "https://cookingblog.example/garlic-butter-pasta",
                "videos": {
                  "video_list": {
                    "V_HLSV4": {"url": "https://v1.pinimg.com/videos/hls/clip.m3u8"},
                    "V_720P": {"url": "https://v1.pinimg.com/videos/mc/720p/clip.mp4"}
                  }
                },
                "images": {"orig": {"url": "https://i.pinimg.com/originals/pasta.jpg"}},
                "rich_metadata": {
                  "title": "Garlic Butter Pasta",
                  "recipe": {
                    "categorized_ingredients": [
                      {"ingredients": [{"amt": "200g", "name": "spaghetti"}, {"amt": "3 cloves", "name": "garlic"}]}
                    ]
                  }
                }
              }
            }
          }
        </script>
      </body></html>
    `;
    const parsed = parsePinterestHtml(html);
    assert.equal(parsed.title, "Garlic Butter Pasta");
    assert.equal(parsed.videoUrl, "https://v1.pinimg.com/videos/mc/720p/clip.mp4");
    assert.equal(parsed.outboundUrl, "https://cookingblog.example/garlic-butter-pasta");
    assert.ok(parsed.caption.includes("200g spaghetti"));
    assert.deepEqual(parsed.carouselImages, ["https://i.pinimg.com/originals/pasta.jpg"]);
  });

  it("parseVimeoConfig and parseStreamablePayload extract direct MP4s and subtitles", () => {
    const vimeo = parseVimeoConfig({
      video: {title: "Artisan Sourdough", owner: {name: "Baker Jane"}},
      request: {
        files: {
          progressive: [
            {height: 1080, url: "https://vod-progressive.akamaized.net/1080.mp4"},
            {height: 720, url: "https://vod-progressive.akamaized.net/720.mp4"},
          ],
        },
        text_tracks: [{lang: "en", url: "/texttrack/123.vtt"}],
      },
    });
    assert.equal(vimeo.title, "Artisan Sourdough");
    assert.equal(vimeo.videoUrl, "https://vod-progressive.akamaized.net/720.mp4");
    assert.equal(vimeo.subtitleUrls[0].url, "https://player.vimeo.com/texttrack/123.vtt");

    const streamable = parseStreamablePayload({
      title: "Quick Omelette",
      thumbnail_url: "//cdn-cf-east.streamable.com/image/abc.jpg",
      files: {"mp4-mobile": {url: "//cdn-cf-east.streamable.com/video/mp4-mobile/abc.mp4"}},
    });
    assert.equal(streamable.videoUrl, "https://cdn-cf-east.streamable.com/video/mp4-mobile/abc.mp4");
    assert.equal(streamable.thumbnailUrl, "https://cdn-cf-east.streamable.com/image/abc.jpg");
  });

  it("parseRedditListingJson extracts companion DASH audio track and outbound recipe link", () => {
    const parsed = parseRedditListingJson([
      {
        data: {
          children: [
            {
              data: {
                title: "Crispy Pork Belly",
                author: "chef_r",
                url_overridden_by_dest: "https://example.com/full-recipe",
                secure_media: {
                  reddit_video: {
                    fallback_url: "https://v.redd.it/abc999/DASH_720.mp4?source=fallback",
                    has_audio: true,
                  },
                },
              },
            },
          ],
        },
      },
    ]);
    assert.ok(parsed);
    assert.equal(parsed.audioUrls[0], "https://v.redd.it/abc999/DASH_AUDIO_128.mp4");
    assert.equal(parsed.outboundUrl, "https://example.com/full-recipe");
  });

  it("parseFacebookHtml rejects login-wall boilerplate in og:description", () => {
    const parsed = parseFacebookHtml(`
      <html>
        <head>
          <meta property="og:title" content="Facebook" />
          <meta property="og:description" content="Log into Facebook to start sharing and connecting with your friends." />
        </head>
        <body></body>
      </html>
    `);
    assert.equal(parsed.caption, "");
    assert.equal(parsed.title, "");
  });

  it("detects direct video/audio/image/pdf URLs and sets platform referer headers", () => {
    assert.equal(isDirectVideoFileUrl("https://cdn.example.com/clip.mp4?token=1"), true);
    assert.equal(isDirectMediaUrl("https://cdn.example.com/cookbook.pdf"), true);
    assert.equal(isDownloadableVideoFileUrl("https://cdn.example.com/stream.m3u8"), false);
    assert.equal(isDownloadableVideoFileUrl("https://cdn.example.com/clip.mp4"), true);
    assert.equal(
        refererHeadersForUrl("https://v16.tiktokcdn.com/clip.mp4")["Referer"],
        "https://www.tiktok.com/",
    );
  });

  it("parseTwitterOEmbed parses official publish.twitter.com oEmbed blockquotes", () => {
    const parsed = parseTwitterOEmbed({
      author_name: "Home Cook",
      html: "<blockquote class=\"twitter-tweet\"><p>Crispy Chili Egg\n2 eggs\n1 tbsp chili oil</p></blockquote>",
    });
    assert.equal(parsed.author, "Home Cook");
    assert.match(parsed.caption, /2 eggs/);
    assert.equal(parsed.title, "Crispy Chili Egg");
  });

  it("extractRecipeItems separates multi-recipe video arrays and falls back to legacy single object", () => {
    const multi = extractRecipeItems({
      needsMoreContent: false,
      recipes: [
        {
          title: "Recipe One",
          ingredients: [{name: "Egg", quantity: 2, unit: "pcs", ingredientId: "egg"}],
          steps: [{instruction: "Beat eggs", timers: [], videoTimestamp: 5, videoEndTimestamp: 20}],
        },
        {
          title: "Recipe Two",
          ingredients: [{name: "Toast", quantity: 2, unit: "slices", ingredientId: "bread"}],
          steps: [{instruction: "Toast bread", timers: [], videoTimestamp: 22, videoEndTimestamp: 45}],
        },
        {
          title: "Incomplete Third",
          ingredients: [],
          steps: [],
        },
      ],
    });
    assert.equal(multi.length, 2);
    assert.equal(multi[0].title, "Recipe One");
    assert.equal(multi[1].title, "Recipe Two");
    assert.equal(hasRecipeResult({recipes: multi}), true);

    const legacy = extractRecipeItems({
      needsMoreContent: false,
      title: "Single Dish",
      ingredients: [{name: "Rice", quantity: 1, unit: "cup", ingredientId: "rice"}],
      steps: [{instruction: "Steam rice", timers: []}],
    });
    assert.equal(legacy.length, 1);
    assert.equal(legacy[0].title, "Single Dish");
  });

  it("extractOutboundRecipeUrlFromText extracts blog or YouTube links from captions and skips self/store links", () => {
    const {extractOutboundRecipeUrlFromText} = require("../src/video");
    assert.equal(
        extractOutboundRecipeUrlFromText(
            "Full recipe at https://www.recipetineats.com/creamy-tuscan-chicken/, save for later!",
            "https://www.instagram.com/reel/abc123/",
        ),
        "https://www.recipetineats.com/creamy-tuscan-chicken/",
    );
    assert.equal(
        extractOutboundRecipeUrlFromText(
            "Shop pans https://amzn.to/xyz or linktr.ee/chef -> https://youtu.be/dQw4w9WgXcQ",
            "https://www.tiktok.com/@chef/video/123",
        ),
        "https://youtu.be/dQw4w9WgXcQ",
    );
    assert.equal(
        extractOutboundRecipeUrlFromText(
            "Check my profile https://www.tiktok.com/@chef and store https://shopee.co.id/pan",
            "https://www.tiktok.com/@chef/video/123",
        ),
        null,
    );
  });

  it("isSchemaRecipeType and findRecipeJsonLd detect schema.org URI variants and nested arrays", () => {
    assert.equal(isSchemaRecipeType("https://schema.org/Recipe"), true);
    assert.equal(isSchemaRecipeType("http://schema.org/Recipe"), true);
    assert.equal(isSchemaRecipeType(["Article", "Recipe"]), true);
    assert.equal(isSchemaRecipeType("WebPage"), false);

    const nested = [
      [
        {"@type": "BreadcrumbList"},
        {"@type": "https://schema.org/Recipe", "name": "Nasi Goreng Kampung"},
      ],
    ];
    const found = findRecipeJsonLd(nested);
    assert.ok(found);
    assert.equal(found.name, "Nasi Goreng Kampung");
  });

  it("executeSchemaOnlyScrape extracts JSON-LD, caches via sendCachedSuccessResponse, and never calls Gemini", async () => {
    const html = `
      <html>
        <head>
          <title>Garlic Butter Noodles</title>
          <script type="application/ld+json">
            {
              "@context": "https://schema.org",
              "@type": "Recipe",
              "name": "Garlic Butter Noodles",
              "author": "Chef Schema",
              "recipeYield": "2 servings",
              "recipeIngredient": ["200 g noodles", "2 tbsp butter", "3 cloves garlic"],
              "recipeInstructions": [
                {"@type": "HowToStep", "text": "Boil noodles for 5 minutes."},
                {"@type": "HowToStep", "text": "Toss with melted garlic butter."}
              ]
            }
          </script>
        </head>
        <body><p>Blog intro text</p></body>
      </html>
    `;
    let geminiCalls = 0;
    let cachedWrites = 0;
    const mockHttp = {
      get: async () => ({
        data: html,
        headers: {"content-type": "text/html; charset=utf-8"},
      }),
    };

    const outcome = await executeSchemaOnlyScrape(
        {
          url: "https://example.com/garlic-butter-noodles",
          canonicalUrlForResponse: "https://example.com/garlic-butter-noodles",
          initialCacheHashes: [],
          cacheHashesToWrite: [],
        },
        {
          scrapeStandardPage: (targetUrl) =>
            scrapeStandardPageEvidence(targetUrl, {
              httpClient: mockHttp,
              dnsLookup: async () => [{address: "93.184.216.34", family: 4}],
            }),
          readCache: async () => null,
          sendCachedSuccessResponse: async (recipePayload, canonicalUrl) => {
            cachedWrites += 1;
            return {
              ...recipePayload,
              needsMoreContent: false,
              canonicalUrl,
              cacheHit: false,
            };
          },
          invokeGemini: () => {
            geminiCalls += 1;
            throw new Error("Gemini must never be invoked in schemaOnly mode");
          },
        },
    );

    assert.equal(outcome.matched, true);
    assert.equal(cachedWrites, 1);
    assert.equal(geminiCalls, 0);
    assert.equal(outcome.payload.needsMoreContent, false);
    assert.equal(outcome.payload.title, "Garlic Butter Noodles");
    assert.equal(outcome.payload.ingredients.length, 3);
    assert.equal(outcome.payload.steps.length, 2);
  });

  it("executeSchemaOnlyScrape supports deterministic Schema.org microdata and skips heuristic headings without Gemini", async () => {
    const microdataHtml = `
      <html>
        <body>
          <div itemscope itemtype="https://schema.org/Recipe">
            <h1 itemprop="name">Microdata Omelette</h1>
            <span itemprop="recipeIngredient">2 eggs</span>
            <span itemprop="recipeIngredient">1 tbsp butter</span>
            <p itemprop="recipeInstructions">Whisk eggs with salt.</p>
            <p itemprop="recipeInstructions">Cook in butter for 3 minutes.</p>
          </div>
        </body>
      </html>
    `;
    let cachedPayload = null;
    const microResult = await executeSchemaOnlyScrape(
        {
          url: "https://example.com/microdata-omelette",
          canonicalUrlForResponse: "https://example.com/microdata-omelette",
        },
        {
          scrapeStandardPage: (targetUrl) =>
            scrapeStandardPageEvidence(targetUrl, {
              dnsLookup: async () => [{address: "93.184.216.34", family: 4}],
              httpClient: {
                get: async () => ({
                  data: microdataHtml,
                  headers: {"content-type": "text/html"},
                }),
              },
            }),
          readCache: async () => null,
          sendCachedSuccessResponse: async (recipePayload, canonicalUrl) => {
            cachedPayload = {
              ...recipePayload,
              needsMoreContent: false,
              canonicalUrl,
              cacheHit: false,
            };
            return cachedPayload;
          },
        },
    );
    assert.equal(microResult.matched, true);
    assert.ok(cachedPayload);
    assert.equal(cachedPayload.title, "Microdata Omelette");
    assert.equal(cachedPayload.ingredients.length, 2);
    assert.equal(cachedPayload.steps.length, 2);

    // Heuristic heading-only HTML (no JSON-LD, no Schema.org microdata) must NOT extract or call Gemini
    const heuristicOnlyHtml = `
      <html>
        <body>
          <h1>Unstructured Pasta</h1>
          <h2>Ingredients</h2>
          <ul><li>200g pasta</li><li>2 cloves garlic</li></ul>
          <h2>Instructions</h2>
          <ol><li>Boil pasta.</li><li>Toss with garlic.</li></ol>
        </body>
      </html>
    `;
    let heuristicCacheWrites = 0;
    const heuristicResult = await executeSchemaOnlyScrape(
        {
          url: "https://example.com/unstructured-pasta",
          canonicalUrlForResponse: "https://example.com/unstructured-pasta",
        },
        {
          scrapeStandardPage: (targetUrl) =>
            scrapeStandardPageEvidence(targetUrl, {
              dnsLookup: async () => [{address: "93.184.216.34", family: 4}],
              httpClient: {
                get: async () => ({
                  data: heuristicOnlyHtml,
                  headers: {"content-type": "text/html"},
                }),
              },
            }),
          readCache: async () => null,
          sendCachedSuccessResponse: async () => {
            heuristicCacheWrites += 1;
          },
        },
    );
    assert.equal(heuristicResult.matched, false);
    assert.equal(heuristicCacheWrites, 0);
    assert.equal(heuristicResult.payload.needsMoreContent, true);
    assert.equal(heuristicResult.payload.schemaOnly, true);
  });

  it("executeSchemaOnlyScrape returns cleanly on scrape error or social video URL without invoking Gemini", async () => {
    const errorOutcome = await executeSchemaOnlyScrape(
        {
          url: "https://example.com/blocked",
          canonicalUrlForResponse: "https://example.com/blocked",
        },
        {
          scrapeStandardPage: async () => {
            throw new Error("403 Forbidden");
          },
        },
    );
    assert.equal(errorOutcome.matched, false);
    assert.equal(errorOutcome.payload.needsMoreContent, true);
    assert.equal(errorOutcome.payload.schemaOnly, true);

    const videoOutcome = await executeSchemaOnlyScrape(
        {
          url: "https://www.tiktok.com/@chef/video/12345",
          canonicalUrlForResponse: "https://www.tiktok.com/@chef/video/12345",
        },
        {
          scrapeStandardPage: async () => {
            throw new Error("Should not scrape video social URL in schemaOnly mode");
          },
        },
    );
    assert.equal(videoOutcome.matched, false);
    assert.equal(videoOutcome.payload.needsMoreContent, true);
    assert.equal(videoOutcome.payload.schemaOnly, true);
  });

  it("normalizeStepClips clamps ends and drops out-of-range starts beyond video duration", () => {
    const {normalizeStepClips, parseIsoDurationSeconds} = require("../src/video");
    assert.equal(parseIsoDurationSeconds("PT4M12S"), 252);
    assert.equal(parseIsoDurationSeconds("PT1H2M3S"), 3723);

    const steps = normalizeStepClips([
      {instruction: "Prep garlic", videoTimestamp: 10, videoEndTimestamp: 60},
      {instruction: "Boil pasta", videoTimestamp: 120, videoEndTimestamp: 260},
      {instruction: "Simmer sauce", videoTimestamp: 300, videoEndTimestamp: 340},
      {instruction: "Serve hot", videoTimestamp: 350, videoEndTimestamp: null},
    ], 240);

    assert.equal(steps[0].videoTimestamp, 10);
    assert.equal(steps[0].videoEndTimestamp, 60);
    assert.equal(steps[1].videoTimestamp, 120);
    assert.equal(steps[1].videoEndTimestamp, 240);
    assert.equal(steps[2].videoTimestamp, null);
    assert.equal(steps[2].videoEndTimestamp, null);
    assert.equal(steps[3].videoTimestamp, null);
    assert.equal(steps[3].videoEndTimestamp, null);
  });

  it("normalizeStepClips converts colon-dropped MM:SS literals within video duration", () => {
    const {normalizeStepClips} = require("../src/video");
    const steps = normalizeStepClips([
      {instruction: "Step 10", videoTimestamp: 608, videoEndTimestamp: 929},
    ], 587);

    // 608 -> 6*60 + 8 = 368s (<= 587s); 929 -> 9*60 + 29 = 569s (<= 587s)
    assert.equal(steps[0].videoTimestamp, 368);
    assert.equal(steps[0].videoEndTimestamp, 569);
  });

  it("dedupeCanonicalImageUrls collapses WordPress resize variants to 1 canonical URL", () => {
    const {dedupeCanonicalImageUrls} = require("../src/video");
    const deduped = dedupeCanonicalImageUrls([
      "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Breast_5-SQ.jpg",
      "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Breast_5-SQ.jpg?resize=500%2C500",
      "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Breast_5-SQ.jpg?resize=500%2C375",
      "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Breast_5-SQ.jpg?resize=480%2C270",
    ]);

    assert.deepEqual(deduped, [
      "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Breast_5-SQ.jpg",
    ]);
  });

  it("parseStructuredIngredientLine strips dual-unit slash prefix", () => {
    const {parseStructuredIngredientLine} = require("../src/video");
    const parsed = parseStructuredIngredientLine(
        "500 g / 1 lb chicken breast, boneless and skinless",
    );
    assert.equal(parsed.quantity, 500);
    assert.equal(parsed.unit, "g");
    assert.equal(parsed.name, "chicken breast, boneless and skinless");
  });

  it("recipeSearchIndexFields indexes CJK title and ingredients without stopword truncation", () => {
    const {recipeSearchIndexFields} = require("../src/config");
    const fields = recipeSearchIndexFields({
      title: "The Best Chinese Egg Fried Rice (鸡蛋炒饭)",
      description:
        "A quick and classic recipe that only takes minutes to make without sticking in a hot wok.",
      sourceAuthor: "Mandy Souped Up Recipes",
      originalLanguage: "en",
      tags: ["beginner", "budget", "vegetarian"],
      ingredients: [{name: "jasmine rice"}, {name: "sesame oil"}],
      visibility: "public",
    });

    assert.ok(fields.searchTokens.length <= 100);
    assert.equal(fields.searchTokens.includes("鸡蛋炒饭"), true);
    assert.equal(fields.searchTokens.includes("jasmine"), true);
    assert.equal(fields.searchTokens.includes("sesame"), true);
    assert.equal(fields.searchTokens.includes("the"), false);
    assert.equal(fields.searchTokens.includes("without"), false);
  });

  it("dedupeCanonicalImageUrls excludes mainImageUrl resize/dimension variants and preserves distinct query params", () => {
    const deduped = dedupeCanonicalImageUrls(
        [
          "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken.jpg",
          "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-500x500.jpg",
          "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken.jpg?resize=640%2C480&ssl=1",
          "https://cdn.example.com/photo.jpg?id=2&w=600",
          "https://cdn.example.com/photo.jpg?id=2",
          "https://cdn.example.com/photo.jpg?id=3",
        ],
        ["https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken.jpg?w=1200"],
    );

    assert.deepEqual(deduped, [
      "https://cdn.example.com/photo.jpg?id=2",
      "https://cdn.example.com/photo.jpg?id=3",
    ]);
  });

  it("stripDualUnitPrefix cleans fractional, unicode, and metric/imperial dual-unit prefixes", () => {
    assert.equal(stripDualUnitPrefix("/ 1 lb ground beef"), "ground beef");
    assert.equal(stripDualUnitPrefix("/   1/2   cup   all-purpose flour"), "all-purpose flour");
    assert.equal(stripDualUnitPrefix("/ ½ lb chicken thighs"), "chicken thighs");
    assert.equal(stripDualUnitPrefix("/ 1.5 lbs baby potatoes"), "baby potatoes");
    assert.equal(stripDualUnitPrefix("/ 2 tbsp olive oil"), "olive oil");
    assert.equal(stripDualUnitPrefix("garlic cloves, minced"), "garlic cloves, minced");
  });

  it("normalizeCachedRecipePayload cleans single-recipe and multi-recipe cache entries and detects no-ops", async () => {
    const dirtyMulti = {
      title: "Two Chicken Dishes",
      mainImageUrl: "https://example.com/hero.jpg?w=1200",
      imageUrls: [
        "https://example.com/hero.jpg",
        "https://example.com/hero-300x300.jpg",
        "https://example.com/extra.jpg?resize=400,300",
        "https://example.com/extra.jpg",
      ],
      ingredients: [
        {name: "/ 1 lb ground beef", quantity: 500, unit: "g", ingredientId: "1_lb_ground_beef"},
        {name: "soy sauce", quantity: 2, unit: "tbsp", ingredientId: "soy_sauce"},
      ],
      steps: [
        {instruction: "Brown beef", videoTimestamp: 10, videoEndTimestamp: 60},
        {instruction: "Simmer", videoTimestamp: 608, videoEndTimestamp: 929},
      ],
      videoDurationSeconds: 587,
      recipes: [
        {
          title: "Dish 1",
          mainImageUrl: "https://example.com/hero.jpg?w=1200",
          imageUrls: [
            "https://example.com/hero.jpg",
            "https://example.com/extra.jpg?w=400",
          ],
          ingredients: [
            {name: "/ 1 lb ground beef", quantity: 500, unit: "g", ingredientId: "1_lb_ground_beef"},
          ],
          steps: [
            {instruction: "Brown beef", videoTimestamp: 10, videoEndTimestamp: 60},
            {instruction: "Simmer", videoTimestamp: 600, videoEndTimestamp: null},
          ],
          videoDurationSeconds: 420,
        },
      ],
    };

    const {normalizedData, changed} = normalizeCachedRecipePayload(dirtyMulti);
    assert.equal(changed, true);
    assert.deepEqual(normalizedData.imageUrls, ["https://example.com/extra.jpg"]);
    assert.equal(normalizedData.ingredients[0].name, "ground beef");
    assert.equal(normalizedData.ingredients[0].ingredientId, "ground_beef");
    assert.equal(normalizedData.ingredients[1].name, "soy sauce");
    assert.equal(normalizedData.steps[1].videoTimestamp, 368);
    assert.equal(normalizedData.steps[1].videoEndTimestamp, 569);

    assert.deepEqual(normalizedData.recipes[0].imageUrls, [
      "https://example.com/extra.jpg?w=400",
    ]);
    assert.equal(normalizedData.recipes[0].ingredients[0].name, "ground beef");
    assert.equal(normalizedData.recipes[0].ingredients[0].ingredientId, "ground_beef");
    // top-level videoDurationSeconds (587) overrides or entry's 420 applies: 600 -> 360 < 420 & 587
    assert.equal(normalizedData.recipes[0].steps[1].videoTimestamp, 360);

    // Running again on the normalized payload must report changed === false
    const secondPass = normalizeCachedRecipePayload(normalizedData);
    assert.equal(secondPass.changed, false);

    // normalizeAndRefreshCacheHit persists only when changed === true and tolerates write errors
    const writes = [];
    const refreshed = await normalizeAndRefreshCacheHit(
        {
          hash: "a".repeat(64),
          data: {
            title: "YouTube Recipe",
            ingredients: [{name: "/ 1 lb chicken", quantity: 450, unit: "g", ingredientId: "old"}],
            steps: [{instruction: "Cook", videoTimestamp: 600, videoEndTimestamp: null}],
          },
        },
        {
          url: "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
          fetchYouTubeMetadata: async () => ({durationSeconds: 420}),
          writeCacheHit: async (hash, payload) => {
            writes.push({hash, payload});
          },
        },
    );
    assert.equal(refreshed.changed, true);
    assert.equal(refreshed.normalizedData.videoDurationSeconds, 420);
    assert.equal(refreshed.normalizedData.ingredients[0].name, "chicken");
    assert.equal(refreshed.normalizedData.ingredients[0].ingredientId, "chicken");
    assert.equal(refreshed.normalizedData.steps[0].videoTimestamp, 360);
    assert.equal(writes.length, 1);
    assert.equal(writes[0].hash, "a".repeat(64));

    // Failing writeCacheHit must not throw
    const safeResult = await normalizeAndRefreshCacheHit(
        {
          hash: "b".repeat(64),
          data: {
            title: "Dirty",
            ingredients: [{name: "/ 1 lb beef", quantity: 450, unit: "g", ingredientId: "old"}],
            steps: [{instruction: "Cook"}],
          },
        },
        {
          url: "https://example.com/beef",
          writeCacheHit: async () => {
            throw new Error("Simulated Firestore write failure");
          },
        },
    );
    assert.equal(safeResult.changed, true);
    assert.equal(safeResult.normalizedData.ingredients[0].name, "beef");
  });

  it("fetchYouTubeMetadataHtmlFallback resolves duration across WEB, TVHTML5, embed HTML, and optional Data API", async () => {
    // 1. ANDROID fails -> WEB Innertube succeeds
    const webMeta = await fetchYouTubeMetadataHtmlFallback("vidWeb12345", {
      youtubeApiKey: "",
      httpClient: {
        get: async () => ({data: "<html><title>Watch</title></html>"}),
        post: async (url, body) => {
          const clientName = body && body.context && body.context.client && body.context.client.clientName;
          if (clientName === "ANDROID") {
            throw new Error("ANDROID blocked");
          }
          if (clientName === "WEB") {
            return {
              data: {
                videoDetails: {title: "Crispy Tofu", author: "Chef Web"},
                microformat: {playerMicroformatRenderer: {lengthSeconds: "412"}},
              },
            };
          }
          throw new Error("Unexpected client");
        },
      },
    });
    assert.equal(webMeta.durationSeconds, 412);
    assert.equal(webMeta.title, "Crispy Tofu");
    assert.equal(webMeta.author, "Chef Web");

    // 2. ANDROID & WEB fail -> TVHTML5_SIMPLY_EMBEDDED_PLAYER succeeds via approxDurationMs
    const tvMeta = await fetchYouTubeMetadataHtmlFallback("vidTv123456", {
      youtubeApiKey: "",
      httpClient: {
        get: async () => {
          throw new Error("watch blocked");
        },
        post: async (url, body) => {
          const clientName = body && body.context && body.context.client && body.context.client.clientName;
          if (clientName === "TVHTML5_SIMPLY_EMBEDDED_PLAYER") {
            return {
              data: {
                streamingData: {
                  formats: [{approxDurationMs: "305200"}],
                },
              },
            };
          }
          return {data: {}};
        },
      },
    });
    assert.equal(tvMeta.durationSeconds, 306);

    // 3. All Innertube clients fail -> /embed/ HTML scrape succeeds
    const embedMeta = await fetchYouTubeMetadataHtmlFallback("vidEmb12345", {
      youtubeApiKey: "",
      httpClient: {
        get: async (url) => {
          if (url.includes("/embed/")) {
            return {
              data: `<script>var ytInitialPlayerResponse = {"videoDetails":{"lengthSeconds":"275","title":"Embed Soup"}};</script>`,
            };
          }
          return {data: "<html></html>"};
        },
        post: async () => {
          throw new Error("Innertube unavailable");
        },
      },
    });
    assert.equal(embedMeta.durationSeconds, 275);
    assert.equal(embedMeta.title, "Embed Soup");

    // 4. Optional YOUTUBE_API_KEY fallback parses ISO-8601 duration when earlier strategies yield none
    const apiMeta = await fetchYouTubeMetadataHtmlFallback("vidApi12345", {
      youtubeApiKey: "test-yt-key-only",
      httpClient: {
        get: async (url) => {
          if (url.includes("googleapis.com/youtube/v3/videos")) {
            return {
              data: {
                items: [{contentDetails: {duration: "PT6M8S"}}],
              },
            };
          }
          return {data: "<html></html>"};
        },
        post: async () => ({data: {}}),
      },
    });
    assert.equal(apiMeta.durationSeconds, 368);

    // 5. Missing YOUTUBE_API_KEY never fails
    const noKeyMeta = await fetchYouTubeMetadataHtmlFallback("vidNone1234", {
      youtubeApiKey: "",
      httpClient: {
        get: async () => ({data: "<html></html>"}),
        post: async () => ({data: {}}),
      },
    });
    assert.equal(noKeyMeta.durationSeconds, null);
  });

  it("normalizeStepClips handles exact-minute MM00, MM:SS strings, null ends, and backwards-jump cleanup", () => {
    // Exact-minute MM00 (600 -> 360 when duration is 420)
    const exactMin = normalizeStepClips([
      {instruction: "Prep", videoTimestamp: 10, videoEndTimestamp: 120},
      {instruction: "Simmer", videoTimestamp: 600, videoEndTimestamp: null},
    ], 420);
    assert.equal(exactMin[0].videoTimestamp, 10);
    assert.equal(exactMin[0].videoEndTimestamp, 120);
    assert.equal(exactMin[1].videoTimestamp, 360);
    assert.equal(exactMin[1].videoEndTimestamp, null);

    // String timestamps ("6:08" -> 368, "01:02:03" -> 3723, "10:00" -> 600 preserved)
    const stringParsed = normalizeStepClips([
      {instruction: "Start", videoTimestamp: "6:08", videoEndTimestamp: "10:00"},
      {instruction: "Long", videoTimestamp: "01:02:03", videoEndTimestamp: null},
    ], 4000);
    assert.equal(stringParsed[0].videoTimestamp, 368);
    assert.equal(stringParsed[0].videoEndTimestamp, 600);
    assert.equal(stringParsed[1].videoTimestamp, 3723);
    assert.equal(stringParsed[1].videoEndTimestamp, null);

    // Backwards jump clears bogus timestamp while preserving instruction & auto-fill skips it
    const monotonic = normalizeStepClips([
      {instruction: "Step 1", videoTimestamp: 10, videoEndTimestamp: null},
      {instruction: "Step 2", videoTimestamp: 120, videoEndTimestamp: null},
      {instruction: "Step 3 bogus jump", videoTimestamp: 35, videoEndTimestamp: 55},
      {instruction: "Step 4", videoTimestamp: 160, videoEndTimestamp: 260},
    ], 240);
    assert.equal(monotonic[0].videoTimestamp, 10);
    assert.equal(monotonic[0].videoEndTimestamp, 120);
    assert.equal(monotonic[1].videoTimestamp, 120);
    assert.equal(monotonic[1].videoEndTimestamp, 160);
    assert.equal(monotonic[2].instruction, "Step 3 bogus jump");
    assert.equal(monotonic[2].videoTimestamp, null);
    assert.equal(monotonic[2].videoEndTimestamp, null);
    assert.equal(monotonic[3].videoTimestamp, 160);
    assert.equal(monotonic[3].videoEndTimestamp, 240);
  });

  it("buildParsedCachePayload preserves sanitized nutrition and parseSchemaOrgRecipe parses NutritionInformation", () => {
    const schemaRecipe = parseSchemaOrgRecipe(
        {
          "@type": "Recipe",
          "name": "Miso Salmon",
          "recipeYield": "2 servings",
          "recipeIngredient": ["200 g salmon", "1 tbsp miso paste"],
          "recipeInstructions": [{"@type": "HowToStep", "text": "Bake for 12 minutes."}],
          "nutrition": {
            "@type": "NutritionInformation",
            "calories": "410 kcal",
            "proteinContent": "34 g",
            "carbohydrateContent": "10 g",
            "fatContent": "24 g",
            "fiberContent": "2 g",
            "sodiumContent": "510 mg",
            "servingSize": "1 fillet",
          },
        },
        "https://example.com/miso-salmon",
    );

    assert.ok(schemaRecipe);
    assert.ok(schemaRecipe.nutrition);
    assert.equal(schemaRecipe.nutrition.calories, 410);
    assert.equal(schemaRecipe.nutrition.protein, 34);
    assert.equal(schemaRecipe.nutrition.carbohydrates, 10);
    assert.equal(schemaRecipe.nutrition.fat, 24);
    assert.equal(schemaRecipe.nutrition.fiber, 2);
    assert.equal(schemaRecipe.nutrition.sodium, 510);
    assert.equal(schemaRecipe.nutrition.basis, "per_serving");
    assert.equal(schemaRecipe.nutrition.source, "manual");

    const cachePayload = buildParsedCachePayload(
        {
          ...schemaRecipe,
          nutrition: {
            ...schemaRecipe.nutrition,
            unknownKey: "drop-me",
            ecoScore: "not-applicable",
          },
        },
        "https://example.com/miso-salmon",
    );

    assert.ok(cachePayload);
    assert.ok(cachePayload.nutrition);
    assert.equal(cachePayload.nutrition.calories, 410);
    assert.equal(cachePayload.nutrition.unknownKey, undefined);
    assert.equal(cachePayload.nutrition.ecoScore, undefined);
  });
});
