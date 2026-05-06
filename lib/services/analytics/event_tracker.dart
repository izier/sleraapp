import 'analytics_service.dart';

class EventTracker {
  EventTracker(this.analytics);
  final AnalyticsService analytics;

  Future<void> track(String event, {Map<String, dynamic>? params}) async {
    await analytics.logEvent(event, params: params);
  }
}
