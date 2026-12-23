import 'package:eduxal_school/online/times.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final winter = DateTime.utc(2026, 12, 23).millisecondsSinceEpoch, summer = DateTime.utc(2026, 7, 1).millisecondsSinceEpoch;
  Map<String, Object?> row(int day, int starts, int ends, String zone) => {'day': day, 'starts': starts, 'ends': ends, 'zone': zone};

  test('times join when they touch or overlap, and split when a part is taken out', () {
    expect(tidy(const [Span(2, 600, 660), Span(1, 60, 120), Span(1, 100, 200), Span(1, 200, 240), Span(3, 90, 90)]), const [Span(1, 60, 240), Span(2, 600, 660)]);
    expect(without(const [Span(1, 60, 240), Span(2, 60, 240)], const Span(1, 100, 120)), const [Span(1, 60, 100), Span(1, 120, 240), Span(2, 60, 240)]);
  });

  test('times read on this clock, over midnight and over the end of the week', () {
    expect(onMyClock([row(1, 1080, 1140, 'Africa/Nairobi')], zone: 'Europe/London', at: winter), const [Span(1, 900, 960)]);
    expect(onMyClock([row(1, 1080, 1140, 'Africa/Nairobi')], zone: 'Europe/London', at: summer), const [Span(1, 960, 1020)]);
    expect(onMyClock([row(1, 60, 120, 'Africa/Nairobi')], zone: 'Europe/London', at: winter), const [Span(7, 1320, 1380)]);
    expect(onMyClock([row(7, 1320, 1440, 'Europe/London')], zone: 'Africa/Nairobi', at: winter), const [Span(1, 60, 180)]);
    // India is 2 h 30 ahead of Kenya: cut by midnight into two days
    expect(onMyClock([row(7, 1260, 1320, 'Africa/Nairobi')], zone: 'Asia/Kolkata', at: winter), const [Span(1, 0, 30), Span(7, 1410, 1440)]);
  });

  test('words', () {
    expect(spansWords([for (var d = 1; d <= 5; d++) Span(d, 1080, 1260), const Span(6, 540, 720)]), 'Mon to Fri 18:00–21:00 · Sat 09:00–12:00');
    expect(spansWords([for (var d = 1; d <= 7; d++) Span(d, 0, 1440)]), 'Every day 00:00–24:00');
    expect(lessonWords(const [Span(1, 1080, 1140), Span(3, 1080, 1140)]), 'Mon, Wed 18:00');
    // a lesson over midnight is one lesson
    expect(lessonWords(const [Span(1, 0, 30), Span(7, 1410, 1440)]), 'Sun 23:30');
  });
}
