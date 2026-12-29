// (3.237.0 – rcl-hr "Smart approvals", lib/wfresolve.js) a step says what it IS – "Verification + Final approval" when one person does
// both at once, "Final approval" for the last – and the people told at the end (for information) close the road; nothing to wait for.
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show regRoad;
import 'package:rcl_mobile/screens/leave.dart' show fyiOf, fyiStep, leaveRoad, stepLabel;

void main() {
  final smart = {
    'step': 1,
    'of': 2,
    'status': 'pending',
    'smart': true,
    'fyi': ['Vikram Shinde', 'Sunita Jadhav'],
    'chain': [
      {'name': 'Asha More', 'what': 'Verification', 'done': true, 'here': false},
      {'name': 'Mahesh Kale', 'what': 'Verification + Final approval', 'done': false, 'here': true, 'final': true},
    ],
  };

  test('each step by its label; the people told at the end are the last line, not a step to wait for', () {
    final r = leaveRoad({'status': 'pending', 'level': 1, 'asked_at': '2026-12-18T05:00:00Z', 'flow': smart});
    expect([for (final s in r.steps.skip(1)) '${s.name}|${s.who}|${s.state}'], [
      'Verification|Asha More|done',
      'Verification + Final approval|Mahesh Kale|now',
      'Informed after approval|Vikram Shinde, Sunita Jadhav|todo',
    ]);
    expect(r.title, 'Step 2 of 2'); // the line "told at the end" is not counted as a step
    expect(r.sub, 'with Mahesh Kale');
    expect(r.holder, 'Mahesh Kale');
  });

  test('a day to set right: the same road', () {
    final r = regRoad({'status': 'pending', 'level': 2, 'asked_at': '2026-12-18T05:00:00Z', 'steps': const [], 'flow': smart}, boss: 'Somebody Else');
    expect(r.title, 'Step 2 of 2');
    expect(r.steps.last.name, 'Informed after approval');
  });

  test('the labels; a server of before (no label) reads as before', () {
    expect(stepLabel({'what': 'Final approval'}), 'Final approval');
    expect(stepLabel({'label': 'Verification + Approval'}), 'Verification + Approval');
    expect(stepLabel({'what': 'Head Office'}), 'Head Office');
    expect(stepLabel({'what': 'Approval'}), 'Approval');
    expect(stepLabel({'stage': 'verify'}), 'Verification');
    expect(stepLabel({'stage': 'approve'}), 'Approval');
    expect(fyiOf({'fyi': ['', 'A']}), ['A']);
    expect(fyiStep({}), isNull);
    expect(fyiStep(null), isNull);
    // a road of before (no fyi): no last line
    final r = leaveRoad({'status': 'pending', 'level': 1, 'asked_at': '2026-12-18T05:00:00Z', 'flow': {'status': 'pending', 'chain': [{'name': 'Asha More', 'what': 'Approval', 'here': true}]}});
    expect(r.steps.length, 2);
  });
}
