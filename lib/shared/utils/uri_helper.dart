class UriHelper {
  static String getDomainName(String url) {
    try {
      final uri = Uri.parse(url);
      final host = uri.host.toLowerCase();
      if (host.isEmpty) return 'Source';
      
      // Remove www.
      var domain = host.startsWith('www.') ? host.substring(4) : host;
      
      // Capitalize first letter and known sites
      if (domain.contains('cookpad')) return 'Cookpad';
      if (domain.contains('youtube') || domain.contains('youtu.be')) return 'YouTube';
      if (domain.contains('instagram')) return 'Instagram';
      if (domain.contains('tiktok')) return 'TikTok';
      
      // Default: uppercase first char
      return domain[0].toUpperCase() + domain.substring(1);
    } catch (_) {
      return 'Source';
    }
  }
}
