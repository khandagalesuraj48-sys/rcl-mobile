/* DELETE MY ACCOUNT (24-12-2026 – for the App Store: App Review 5.1.1 v "you must also offer account deletion within the app"; Google Play asks
 * the same of an app with accounts). Menu → Privacy → "Delete my account…", on every phone. It is his REQUEST – asked first, then sent to
 * Sketchline through the Portal (api/auth `deleteAsk`): written in the Activity, the Super Admins told. Nothing is deleted by the press
 * itself: the organisation's own records (attendance, salary, entries) may have to be kept by law – what goes and what stays is said here
 * and on the website (Data Deletion). Asked already: when, and he may take it back. A Portal of before (it does not know the action):
 * the website's page with the steps. */
import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../core/session.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import '../ui/royal.dart';

const kDeletePage = 'https://sketchline.si/data-deletion-instructions';

String _w(String en, String mr, String hi) => switch (Lang.i.code) { 'mr' => mr, 'hi' => hi, _ => en };

class AccountDeleteScreen extends StatefulWidget {
  const AccountDeleteScreen({super.key});
  @override
  State<AccountDeleteScreen> createState() => _AccountDeleteScreenState();
}

class _AccountDeleteScreenState extends State<AccountDeleteScreen> {
  bool loading = true, busy = false, old = false;
  String at = '', err = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _call('look'));
  }

  Future<void> _call(String what) async {
    final Session s = SessionScope.read(context);
    setState(() => busy = what != 'look');
    try {
      final r = await s.api.auth({'action': 'deleteAsk', 'do': what});
      if (!mounted) return;
      setState(() {
        at = '${r['at'] ?? ''}';
        err = '';
      });
      if (what == 'ask') toast(context, _w('Your request is sent.', 'तुमची विनंती पाठवली.', 'आपका अनुरोध भेज दिया।'));
      if (what == 'back') toast(context, _w('Your request is taken back.', 'तुमची विनंती मागे घेतली.', 'आपका अनुरोध वापस लिया।'));
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => e.status == 404 ? old = true : err = errText(e));
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          busy = false;
        });
      }
    }
  }

  Future<void> _ask() async {
    final yes = await ask(
        context,
        _w('Delete my account?', 'माझे account काढून टाकायचे?', 'मेरा account हटाना है?'),
        _w('Your request goes to Sketchline. They confirm that it is really you, delete your account and tell you. After that you cannot sign in.', 'तुमची विनंती Sketchline कडे जाईल. ती तुम्हीच केली आहे याची खात्री करून ते account काढतील व तुम्हाला कळवतील. त्यानंतर sign in करता येणार नाही.',
            'आपका अनुरोध Sketchline को जाएगा। वे पक्का करेंगे कि यह आप ही हैं, account हटाएँगे और आपको बताएँगे। उसके बाद sign in नहीं होगा।'),
        yes: _w('Send the request', 'विनंती पाठवा', 'अनुरोध भेजें'),
        danger: true);
    if (yes && mounted) await _call('ask');
  }

  Widget _head(String t) => Padding(padding: const EdgeInsets.only(top: DS.s4, bottom: DS.s2), child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)));
  Widget _dot(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 7, right: 10), child: Icon(Icons.circle_outlined, size: 5, color: C.muted)),
        Expanded(child: Text(t, style: const TextStyle(fontSize: 14, height: 1.4))),
      ]));

  String get _when {
    final d = DateTime.tryParse(at)?.toLocal();
    return d == null ? '' : '${'${d.day}'.padLeft(2, '0')}-${'${d.month}'.padLeft(2, '0')}-${d.year}';
  }

  @override
  Widget build(BuildContext context) => RoyalPage(child: Scaffold(
        appBar: AppBar(flexibleSpace: const BarGround(), title: Text(_w('Delete my account', 'माझे account काढून टाका', 'मेरा account हटाएँ'))),
        body: SafeArea(
          child: ListView(padding: DS.pageInsets(context), children: [
            _head(_w('What is deleted', 'काय काढले जाते', 'क्या हटाया जाता है')),
            _dot(_w('Your sign-in: name, mobile number, e-mail, password, photo and settings', 'तुमचे sign-in: नाव, mobile number, e-mail, password, photo आणि settings', 'आपका sign-in: नाम, mobile number, e-mail, password, photo और settings')),
            _dot(_w('Your face registration and its pictures', 'तुमची face नोंदणी आणि तिचे photo', 'आपका face registration और उसकी तस्वीरें')),
            _dot(_w('Copies of your identity and bank papers that your organisation need not keep', 'ओळखपत्रे व bank कागदांच्या प्रती – ज्या तुमच्या संस्थेला ठेवणे बंधनकारक नाही', 'पहचान और bank कागज़ों की प्रतियाँ – जिन्हें रखना संस्था के लिए ज़रूरी नहीं')),
            _dot(_w('Your location history, voice notes and questions to Lion', 'तुमचा location इतिहास, voice notes आणि Lion ला विचारलेले प्रश्न', 'आपका location इतिहास, voice notes और Lion से पूछे सवाल')),
            _head(_w('What may have to stay', 'काय ठेवावे लागू शकते', 'क्या रखना पड़ सकता है')),
            _dot(_w('Your organisation\'s work records – attendance, salary, entries and approvals – as long as the law or the organisation needs them', 'तुमच्या संस्थेच्या कामाच्या नोंदी – हजेरी, पगार, entries व मंजुरी – कायद्याने किंवा संस्थेला लागतात तोपर्यंत', 'आपकी संस्था के काम के रिकॉर्ड – हाज़िरी, वेतन, entries और मंज़ूरी – जब तक क़ानून या संस्था को चाहिए')),
            const SizedBox(height: DS.s4),
            if (loading)
              const Center(child: Padding(padding: EdgeInsets.all(DS.s4), child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6))))
            else if (old)
              FilledButton(
                  key: const Key('acc-del-web'),
                  onPressed: () => launchUrl(Uri.parse(kDeletePage), mode: LaunchMode.externalApplication),
                  child: Text(_w('Open the steps', 'पायऱ्या उघडा', 'तरीका खोलें')))
            else if (at.isNotEmpty) ...[
              InfoLine(_w('Your request was sent on $_when. Sketchline contacts you about it.', 'तुमची विनंती $_when ला पाठवली आहे. Sketchline तुमच्याशी संपर्क करेल.', 'आपका अनुरोध $_when को भेजा गया। Sketchline आपसे संपर्क करेगा।'), key: const Key('acc-del-sent')),
              const SizedBox(height: DS.s3),
              OutlinedButton(key: const Key('acc-del-back'), onPressed: busy ? null : () => _call('back'), child: Text(_w('Take my request back', 'विनंती मागे घ्या', 'अनुरोध वापस लें'))),
            ] else
              FilledButton(
                  key: const Key('acc-del-ask'),
                  style: FilledButton.styleFrom(backgroundColor: C.badFill, foregroundColor: Colors.white),
                  onPressed: busy ? null : _ask,
                  child: Text(_w('Ask to delete my account', 'Account काढण्याची विनंती करा', 'Account हटाने का अनुरोध करें'))),
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: InfoLine(err, bad: true)),
            const SizedBox(height: DS.s3),
            TextButton(onPressed: () => launchUrl(Uri.parse(kDeletePage), mode: LaunchMode.externalApplication), child: Text(_w('How it works', 'हे कसे होते', 'यह कैसे होता है'))),
          ]),
        ),
      ));
}
