import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/utils/step_timer_parser.dart';

void main() {
  group('StepTimerParser', () {
    test('parses english minutes and hours', () {
      expect(StepTimerParser.parseFirstDurationSeconds('Boil for 10 minutes'), 600);
      expect(StepTimerParser.parseFirstDurationSeconds('Simmer for 15 mins'), 900);
      expect(StepTimerParser.parseFirstDurationSeconds('Bake for 1 hour'), 3600);
      expect(StepTimerParser.parseFirstDurationSeconds('Roast for 1.5 hrs'), 5400);
      expect(StepTimerParser.parseFirstDurationSeconds('Rest for 30 seconds'), 30);
    });

    test('parses indonesian menit, jam, and dtk', () {
      expect(StepTimerParser.parseFirstDurationSeconds('Rebus selama 15 menit'), 900);
      expect(StepTimerParser.parseFirstDurationSeconds('Masak 10 mnt sampai matang'), 600);
      expect(StepTimerParser.parseFirstDurationSeconds('Ungkep selama 1 jam'), 3600);
      expect(StepTimerParser.parseFirstDurationSeconds('Diamkan 30 detik'), 30);
      expect(StepTimerParser.parseFirstDurationSeconds('Kocok selama 45 dtk'), 45);
    });

    test('parses indonesian phrases and fractions', () {
      expect(StepTimerParser.parseFirstDurationSeconds('Panggang selama setengah jam'), 1800);
      expect(StepTimerParser.parseFirstDurationSeconds('Tutup selama seperempat jam'), 900);
      expect(StepTimerParser.parseFirstDurationSeconds('Kukus 1/2 jam'), 1800);
    });

    test('parses ranges using upper bound', () {
      expect(StepTimerParser.parseFirstDurationSeconds('Tumis selama 3-5 menit'), 300);
      expect(StepTimerParser.parseFirstDurationSeconds('Bake for 20 to 25 mins'), 1500);
    });

    test('formats duration into readable string', () {
      expect(StepTimerParser.formatDuration(60), '1m');
      expect(StepTimerParser.formatDuration(900), '15m');
      expect(StepTimerParser.formatDuration(3600), '1h');
      expect(StepTimerParser.formatDuration(5400), '1h 30m');
      expect(StepTimerParser.formatDuration(45), '45s');
    });

    test('detectTimers returns empty for text without duration', () {
      expect(StepTimerParser.detectTimers('Chop the onions finely and set aside'), isEmpty);
    });
  });
}

