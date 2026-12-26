/**
 * Slera Cloud Functions Entrypoint
 *
 * Implements lazy on-demand module evaluation via property getters to drastically
 * accelerate Cloud Functions cold start performance across all endpoints and triggers.
 */

const {setGlobalOptions} = require("firebase-functions/v2");

setGlobalOptions({region: "us-central1"});

module.exports = {
  // Video & URL Recipe Parsing (ToS-safe metadata & user-media parsing; no third-party video scraping)
  get scrapevideometadata() {
    return require("./src/video").scrapevideometadata;
  },

  // User Management
  get resolveusername() {
    return require("./src/user").resolveusername;
  },
  get updateusername() {
    return require("./src/user").updateusername;
  },

  // Household Management
  get invitehouseholdmember() {
    return require("./src/household").invitehouseholdmember;
  },
  get removehouseholdmember() {
    return require("./src/household").removehouseholdmember;
  },
  get joinhousehold() {
    return require("./src/household").joinhousehold;
  },
  get accepthouseholdinvite() {
    return require("./src/household").accepthouseholdinvite;
  },
  get declinehouseholdinvite() {
    return require("./src/household").declinehouseholdinvite;
  },
  get cancelhouseholdinvite() {
    return require("./src/household").cancelhouseholdinvite;
  },
  get createhousehold() {
    return require("./src/household").createhousehold;
  },
  get switchhousehold() {
    return require("./src/household").switchhousehold;
  },
  get deletehousehold() {
    return require("./src/household").deletehousehold;
  },
  get prepareaccountdeletion() {
    return require("./src/household").prepareaccountdeletion;
  },

  // Slera Sparks Ledger & Billing (internal backend collection: ai_credit_accounts)
  get spendaicredit() {
    return require("./src/ai_credits").spendaicredit;
  },
  get refundaicredit() {
    return require("./src/ai_credits").refundaicredit;
  },
  get upgradeguestaccount() {
    return require("./src/guest").upgradeguestaccount;
  },
  get mergeguestaccount() {
    return require("./src/guest").mergeguestaccount;
  },
  get cleanupinactiveguests() {
    return require("./src/guest").cleanupinactiveguests;
  },
  get admobssvcallback() {
    return require("./src/ad_rewards").admobssvcallback;
  },
  get verifysubscriptionpurchase() {
    return require("./src/billing").verifysubscriptionpurchase;
  },
  get revenuecatwebhook() {
    return require("./src/billing").revenuecatwebhook;
  },
  get claimreversetrial() {
    return require("./src/billing").claimreversetrial;
  },
  get onUserCreatedGrantReverseTrial() {
    return require("./src/billing").onUserCreatedGrantReverseTrial;
  },

  // Recipes & Variations
  get importparsedrecipe() {
    return require("./src/recipes").importparsedrecipe;
  },
  get publishpublicvariation() {
    return require("./src/recipes").publishpublicvariation;
  },
  get backfillrecipesearchindex() {
    return require("./src/recipes").backfillrecipesearchindex;
  },
  get claimcreatorrecipe() {
    return require("./src/recipes").claimcreatorrecipe;
  },

  // Social & Dynamic Preview Cards
  get rendersharecard() {
    return require("./src/social").rendersharecard;
  },
  get onFollowCreated() {
    return require("./src/social").onFollowCreated;
  },
  get onChatMessageCreated() {
    return require("./src/social").onChatMessageCreated;
  },

  // Grocery E-Commerce & Instacart IDP
  get createinstacartrecipelink() {
    return require("./src/instacart").createinstacartrecipelink;
  },

  // Market Trends (`getregionalmarketbasket`) parked in `deferred_features/market_radar/`.

  // Crowdsourced Price Contributions (write triggers)
  get onProductMappingContributionCreated() {
    return require("./src/price_contributions").onProductMappingContributionCreated;
  },
  get onIngredientPriceContributionCreated() {
    return require("./src/price_contributions").onIngredientPriceContributionCreated;
  },

  // Messaging Receipt Forwarding Webhook parked in `deferred_features/messaging_receipt_bot/`.

  // Real-Time Social Aggregate Triggers
  get onRecipeRatingWritten() {
    return require("./src/social_triggers").onRecipeRatingWritten;
  },
  get onRecipeLikeCreated() {
    return require("./src/social_triggers").onRecipeLikeCreated;
  },
  get onRecipeLikeDeleted() {
    return require("./src/social_triggers").onRecipeLikeDeleted;
  },
  get onRecipeSaveCreated() {
    return require("./src/social_triggers").onRecipeSaveCreated;
  },
  get onRecipeSaveDeleted() {
    return require("./src/social_triggers").onRecipeSaveDeleted;
  },
  get onRecipePlanCreated() {
    return require("./src/social_triggers").onRecipePlanCreated;
  },
  get onRecipePlanDeleted() {
    return require("./src/social_triggers").onRecipePlanDeleted;
  },
  get onRecipeCommentCreated() {
    return require("./src/social_triggers").onRecipeCommentCreated;
  },
  get onRecipeCommentDeleted() {
    return require("./src/social_triggers").onRecipeCommentDeleted;
  },
  get onRecipeReplyCreated() {
    return require("./src/social_triggers").onRecipeReplyCreated;
  },
  get onRecipeReplyDeleted() {
    return require("./src/social_triggers").onRecipeReplyDeleted;
  },
  get onCommentLikeCreated() {
    return require("./src/social_triggers").onCommentLikeCreated;
  },
  get onCommentLikeDeleted() {
    return require("./src/social_triggers").onCommentLikeDeleted;
  },
  get onReplyLikeCreated() {
    return require("./src/social_triggers").onReplyLikeCreated;
  },
  get onReplyLikeDeleted() {
    return require("./src/social_triggers").onReplyLikeDeleted;
  },
  get onVideoPostCreated() {
    return require("./src/social_triggers").onVideoPostCreated;
  },
  get onVideoLikeCreated() {
    return require("./src/social_triggers").onVideoLikeCreated;
  },
  get onVideoLikeDeleted() {
    return require("./src/social_triggers").onVideoLikeDeleted;
  },
  get onVideoSaveCreated() {
    return require("./src/social_triggers").onVideoSaveCreated;
  },
  get onVideoSaveDeleted() {
    return require("./src/social_triggers").onVideoSaveDeleted;
  },
  get onVideoReportCreated() {
    return require("./src/social_triggers").onVideoReportCreated;
  },
  get onUserRepostCreated() {
    return require("./src/social_triggers").onUserRepostCreated;
  },
  get onUserRepostDeleted() {
    return require("./src/social_triggers").onUserRepostDeleted;
  },
  get onPostLikeCreated() {
    return require("./src/social_triggers").onPostLikeCreated;
  },
  get onPostLikeDeleted() {
    return require("./src/social_triggers").onPostLikeDeleted;
  },
  get onPostCommentCreated() {
    return require("./src/social_triggers").onPostCommentCreated;
  },
  get onPostCommentDeleted() {
    return require("./src/social_triggers").onPostCommentDeleted;
  },
  get onPostReplyCreated() {
    return require("./src/social_triggers").onPostReplyCreated;
  },
  get onPostReplyDeleted() {
    return require("./src/social_triggers").onPostReplyDeleted;
  },
  get onPostCommentLikeCreated() {
    return require("./src/social_triggers").onPostCommentLikeCreated;
  },
  get onPostCommentLikeDeleted() {
    return require("./src/social_triggers").onPostCommentLikeDeleted;
  },
  get onPostReplyLikeCreated() {
    return require("./src/social_triggers").onPostReplyLikeCreated;
  },
  get onPostReplyLikeDeleted() {
    return require("./src/social_triggers").onPostReplyLikeDeleted;
  },
};

