/* (05-12-2026, his words: "kahi compny madhe employe releve zale nantr rejoining pn krto ok rejoing krtana employee save add hyla hawa fkt
 * confirmation pop up ki yana rejoin kraych ahe ka") HR says the new person is a RELIEVED employee (409 'rejoin' with who he is): the app asks
 * "Rejoin him?" – his id when yes (sent again with `rejoin`), '' when no, null when the refusal is not that. The server then makes HIS OWN
 * record active again (the same code, his history stays) – the same as the web (rcl-hr public/index.html HRREJOIN). */
import 'package:flutter/widgets.dart';

import '../core/api.dart' show ApiError;
import '../core/lang.dart';
import 'widgets.dart' show ask;

Future<String?> askRejoin(BuildContext context, Object e) async {
  if (e is! ApiError || e.code != 'rejoin') return null;
  final d = e.data['rejoin'];
  if (d is! Map || '${d['id'] ?? ''}'.isEmpty) return null;
  final yes = await ask(context, Lang.i.pair('Rejoin him?', 'परत join करायचे?'), e.message, yes: Lang.i.pair('Yes, rejoin', 'हो, rejoin करा'), no: Lang.i.pair('No', 'नाही'));
  return yes ? '${d['id']}' : '';
}
