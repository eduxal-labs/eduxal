import 'package:flutter_test/flutter_test.dart';

import 'package:eduxal_school/screens/mpesa.dart';
import 'package:eduxal_school/screens/transfers.dart';

void main() {
  test('prompts are whole units, rounded up', () {
    expect(wholeUp(0), 0);
    expect(wholeUp(100), 100);
    expect(wholeUp(101), 200);
    expect(wholeUp(1234550), 1234600);
    expect(wholeUp(-5), 0);
  });

  test('failed prompts read in plain words', () {
    expect(requestResult('1 The balance is insufficient for the transaction'), contains('not enough money'));
    expect(requestResult('1037 DS timeout user cannot be reached'), contains('could not be reached'));
    expect(requestResult('2001 The initiator information is invalid'), contains('PIN'));
    expect(requestResult('4999 something odd'), 'Something odd.');
    expect(requestResult(null), 'M-Pesa could not complete the payment.');
  });

  test('what goes with a transfer', () {
    expect(goingWith(false, false), 'school records');
    expect(goingWith(true, false), 'school records and health records');
    expect(goingWith(true, true), 'school records, health records and discipline records');
  });
}
