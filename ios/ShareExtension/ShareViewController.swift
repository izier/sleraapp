import receive_sharing_intent

/// Template Share Extension entry point for `receive_sharing_intent`.
/// Auto-redirects shared URLs, images, and videos straight into Slera's
/// `sharedRecipeIntentProvider` import flow once wired in Xcode.
class ShareViewController: RSIShareViewController {
    override func shouldAutoRedirect() -> Bool {
        return true
    }
}
