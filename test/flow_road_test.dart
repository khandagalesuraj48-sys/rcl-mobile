// (3.186.0) a request on HR's Approval Workflow: every step with its person's name – screens/leave.dart flowRoad
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show regRoad, reqState;
import 'package:rcl_mobile/screens/leave.dart' show leaveRoad;

void main() {
  final flow = {
    'step': 1,
    'of': 3,
    'status': 'pending',
    'waits': 'Verification – Sunita Jadhav',
    'chain': [
      {'name': 'Mahesh Kale', 'what': 'Approval', 'done': true, 'here': false},
      {'name': 'Sunita Jadhav', 'what': 'Verification', 'done': false, 'here': true},
      {'name': 'Vikram Shinde', 'what': 'Head Office', 'done': false, 'here': false},
    ],
  };

  test('a leave on a workflow: Sent, then each step with its name; it says the step and who it waits for', () {
    final r = leaveRoad({'status': 'pending', 'level': 2, 'asked_at': '2026-12-04T05:00:00Z', 'flow': flow, 'waits': {'stage': 'verify', 'who': [{'role': 'person', 'name': 'Sunita Jadhav'}], 'text': 'Waits for verification: Sunita Jadhav'}});
    expect(r.steps.length, 4);
    expect([for (final s in r.steps.skip(1)) '${s.name}|${s.who}|${s.state}'], ['Approval|Mahesh Kale|done', 'Verification|Sunita Jadhav|now', 'Head Office|Vikram Shinde|todo']);
    expect(r.title, 'Step 2 of 3');
    expect(r.sub, 'with Sunita Jadhav');
    expect(r.holder, 'Sunita Jadhav');
    expect(r.tone, 'w');
  });

  test('a day to set right on a workflow: the same road; the list line names the person', () {
    final q = {'status': 'pending', 'level': 2, 'asked_at': '2026-12-04T05:00:00Z', 'steps': const [], 'flow': flow};
    final r = regRoad(q, boss: 'Somebody Else');
    expect(r.title, 'Step 2 of 3');
    expect(r.holder, 'Sunita Jadhav');
    expect(reqState(q, 'Forgot to punch').$3, 'Forgot to punch · pending with Verification – Sunita Jadhav');
  });

  test('no workflow (a request of before, a server of before): the road of before', () {
    final r = leaveRoad({'status': 'pending', 'level': 1, 'asked_at': '2026-12-04T05:00:00Z'});
    expect(r.title, 'Under verification');
    final g = regRoad({'status': 'pending', 'level': 2, 'asked_at': '2026-12-04T05:00:00Z', 'steps': const []}, boss: 'Amit Patil');
    expect(g.title, 'Pending approval');
    // a decided one keeps its own road even when the server still sends where it was
    expect(leaveRoad({'status': 'approved', 'level': 2, 'asked_at': '2026-12-04T05:00:00Z', 'flow': flow}).tone, 'a');
  });
}
