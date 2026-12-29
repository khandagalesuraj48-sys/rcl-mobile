// rcl-hr's Work chat for the tests; made-up people.
import 'package:rcl_mobile/core/chat_seal.dart';

/// rcl-hr's Messages, as small as the screens need
class Chat {
  final sent = <Map>[], asked = <Map>[];
  bool cut = false;
  int unread = 3;
  bool closed = false;
  final topic = <String, dynamic>{'kind': 'leave', 'ref': '7', 'title': '', 'info': {'emp': 'g', 'from': '2026-10-20', 'to': '2026-10-21', 'days': 2}, 'closed': null};
  Map<String, dynamic> get t => {...topic, 'closed': closed ? {'at': '2026-10-14T04:30:00Z', 'why': 'approved', 'by': 'me'} : null};

  /// what the pop-up brings (null: nothing)
  List<Map<String, dynamic>>? pops;

  /// Ganesh's phone (its key is there from the start) and what the app said of its own key
  final peer = ChatSeal.other();
  String myKid = '';
  final keys = <String, String>{}, put = <String, List<int>>{};
  bool newApp = true;
  Map<String, dynamic> who(String id, String name, String code) => {'id': id, 'name': name, 'code': code, 'designation': 'Supervisor', 'photo': '', 'left': false};
  late List<Map<String, dynamic>> msgs = [
    {'id': 1, 'mine': true, 'text': 'Why are you late today?', 'at': '2026-10-14T03:54:00Z', 'files': [], 'about': {'day': '2026-10-14', 'in': '09:22', 'late': 22}},
    {'id': 2, 'mine': false, 'text': 'Sir, the tyre was punctured on the way.', 'at': '2026-10-14T03:55:00Z', 'files': [{'k': 'photo', 'n': 'Tyre.jpg', 's': 9, 't': 'x.y'}]},
    {'id': 3, 'mine': true, 'text': 'OK. See this plan and start work.', 'at': '2026-10-14T03:57:00Z', 'files': [{'k': 'pdf', 'n': 'Today work plan.pdf', 's': 9, 't': 'x.z'}]},
  ];
  Map<String, dynamic> call(Map b) {
    asked.add(b);
    switch ('${b['action']}') {
      case 'chatHome':
        return {'ok': true, 'on': true, 'unread': unread};
      case 'chatList':
        return {
          'ok': true, 'me': 'me', 'unread': unread,
          'rows': [
            {'id': 5, 'who': who('g', 'Ganesh Pawar', 'E00031'), 'last': 'Yes Sir, starting now', 'at': '2026-10-14T03:59:00Z', 'mine': false, 'n': unread, 'topic': t},
            {'id': 6, 'who': who('a', 'Amit Patil', 'E00003'), 'last': 'Culvert photos sent', 'at': '2026-10-13T08:00:00Z', 'mine': true, 'n': 0, 'topic': {'kind': 'task', 'ref': '3', 'title': 'Culvert 12/400 marking', 'info': {'emp': 'a', 'due': '2026-10-13'}, 'closed': {'at': '2026-10-13T08:10:00Z', 'why': 'accepted', 'by': 'me'}}},
            {'id': 7, 'who': who('v', 'Vikas Kadam', 'E00032'), 'last': 'Noted', 'at': '2026-10-01T08:00:00Z', 'mine': true, 'n': 0, 'topic': null},
          ],
          'reqs': [
            {'kind': 'leave', 'id': 44, 'own': false, 'emp': 'y', 'status': 'pending', 'day': '2026-10-30', 'to': '2026-10-31', 'waits': false, 'at': '2026-10-13T09:00:00Z', 'last': 'Who takes your work?', 'mine': true, 'who': who('y', 'Yogesh Bhosale', 'E00033'), 'talk': [{'who': 'asked', 'name': 'Sujit Mule', 'note': 'Who takes your work?', 'at': '2026-10-13T09:00:00Z'}, {'who': 'answered', 'name': 'Yogesh Bhosale', 'note': 'Ganesh Pawar', 'at': '2026-10-13T09:10:00Z', 'files': [{'k': 'pdf', 'n': 'Handover.pdf', 's': 9, 't': 'x.q'}]}]},
          ],
        };
      case 'chatOpen':
        unread = 0;
        return {'ok': true, 'id': 5, 'who': who('g', 'Ganesh Pawar', 'E00031'), 'write': !closed, 'may_close': !closed, 'topic': t, 'more': false, 'seen': 1, 'msgs': msgs, 'kid': newApp ? peer.kid : '', 'my_kid': myKid, 'keys': {...keys, if (newApp) peer.kid: peer.pub}, 'online': true, 'seen_at': ''};
      case 'chatKey':
        myKid = '${b['kid']}';
        keys[myKid] = '${b['pub']}';
        return {'ok': true, 'kid': myKid};
      case 'chatReact':
        msgs = [for (final m in msgs) m['id'] == b['id'] ? {...m, 'react': {'me': b['r'], 'other': ''}} : m];
        return {'ok': true, 'r': b['r']};
      case 'chatPinOpen':
        return {'ok': true, 'has': false};
      case 'chatPinSave':
        return {'ok': true};
      case 'chatSend':
        sent.add(b);
        if (cut) {
          cut = false;
          return {'error': 'HR is busy – please try again.', 'code': 'x', 'status': 409};
        }
        final m = {'id': msgs.length + 1, 'mine': true, 'text': '', 'enc': b['enc'], 'kind': b['kind'], 'at': '2026-10-14T04:10:00Z', 'files': [for (final _ in b['files'] as List) {'k': 'bin', 'n': '', 's': 1, 't': 'x.n'}]};
        msgs = [...msgs, m];
        return {'ok': true, 'id': 5, 'msg': m, 'topic': t};
      case 'chatPeople':
        return {'ok': true, 'total': 1, 'people': [{...who('g', 'Ganesh Pawar', 'E00031'), 'why': 'team'}]};
      case 'chatTopics':
        return {'ok': true, 'today': '2026-10-14', 'items': {'leave': [{'ref': '7', 'title': '', 'info': topic['info'], 'mine': false}], 'task': [{'ref': '3', 'title': 'Culvert 12/400 marking', 'info': {'emp': 'g', 'due': '2026-10-15'}}, {'ref': '4', 'title': 'Pier P4 bar bending', 'info': {'emp': 'g', 'due': '2026-10-16'}}], 'loan': [], 'document': [{'ref': 'pan', 'title': 'PAN card', 'info': {'emp': 'g'}}]}};
      case 'chatClose':
        closed = true;
        return {'ok': true, 'id': 5, 'topic': t};
      case 'chatPop':
        return {'ok': true, 'rows': pops ?? [], 'my_kid': myKid, 'keys': {...keys, peer.kid: peer.pub}};
      case 'chatSeen':
        return {'ok': true};
      case 'chatFileUrl':
        return {'ok': true, 'path': b['kind'] == 'bin' ? 'chat/f/1.bin' : 'chat/f/1.jpg', 'url': 'https://photos.test/hr-docs/chat/f/1.jpg'};
      case 'chatFile':
        return {'ok': true, 'url': 'https://photos.test/hr-docs/chat/f/1.jpg'};
    }
    return {'error': 'no', 'status': 400};
  }
}

