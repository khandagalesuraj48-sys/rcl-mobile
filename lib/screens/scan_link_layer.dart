/* (3.41.0) A "Scan with Mobile" QR code waiting (core/scan_link.dart) is opened here as soon as it can be – over every screen of
 * the app: he is signed in, the lock is open, the QR code's site is open (another of HIS sites: opened first by itself), then the
 * capture screen (attach_box.dart CaptureScreen). Signed out: it waits for the sign-in. A site he does not have: said, and dropped.
 * (3.42.0) A notification pressed (core/push.dart PushTap) the same way: Approvals, the call (Answer: answered), missed calls. */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../core/cheer.dart';
import '../core/applock.dart';
import '../core/attend_send.dart' show AttendSender;
import '../core/rtc.dart' show Rtc;
import '../core/scan_link.dart';
import '../core/session.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import '../core/notes.dart';
import '../core/push.dart' show PushTap;
import 'approvals.dart' show ApprovalsScreen;
import 'attach_box.dart' show CaptureScreen;
import 'attend_reqs.dart' show HrAsk;
import '../core/attend_remind.dart' show AttendRemind;
import 'attend_alerts.dart' show AttendAlertsScreen;
import 'attendance.dart' show AttendMonthScreen, hrModule, hrSite, kHrHome, kMyAttendance, openAttendanceOver;
import 'hr_me.dart' show MyDocsScreen, CompanyPoliciesScreen, SalarySlipsScreen, MyTeamScreen;
import 'cheer_screens.dart' show BdayScreen, BdaysScreen;
import 'messages.dart' show ChatScreen;
import 'my_requests.dart' show MyRequestsScreen;
import 'hr_office.dart' as hro show ApprovalsScreen, ReleasePhoneScreen;
import 'hr_shell.dart' show hrAsk;
import 'leave.dart' show LeaveScreen;
import 'my_assets.dart' show MyAssetsScreen; // (3.258.0)
import 'my_loans.dart' show MyLoansScreen;
import 'my_money.dart' show MyMoneyScreen;
import 'my_tasks.dart' show MyTasksScreen; // (3.262.0)
import 'work_team.dart' show TeamWorkScreen, WorkSummaryScreen;
import '../ui/hr_skin.dart' show hrRoute;
import 'notes_screens.dart' show NotesScreen;
import 'call.dart' show CallPickScreen;
import 'slb_admin.dart' show LiveTrackingScreen;
import 'smart_logbook.dart' show SmartLogBookScreen;

class ScanLinkLayer extends StatefulWidget {
  const ScanLinkLayer({super.key, required this.nav, required this.child, this.lock});
  final GlobalKey<NavigatorState> nav;
  final AppLock? lock;
  final Widget child;
  @override
  State<ScanLinkLayer> createState() => _ScanLinkLayerState();
}

class _ScanLinkLayerState extends State<ScanLinkLayer> {
  bool _busy = false;
  String _switchedFor = ''; // the code whose site was opened already (never again in a loop)

  @override
  void initState() {
    super.initState();
    ScanLink.i.addListener(_soon);
    widget.lock?.addListener(_soon);
  }

  @override
  void didUpdateWidget(covariant ScanLinkLayer old) {
    super.didUpdateWidget(old);
    if (old.lock != widget.lock) {
      // (3.127.0) another lock given: listen to the new one
      old.lock?.removeListener(_soon);
      widget.lock?.addListener(_soon);
    }
  }

  @override
  void dispose() {
    ScanLink.i.removeListener(_soon);
    widget.lock?.removeListener(_soon);
    super.dispose();
  }

  // (after this frame – and a frame is asked for: on a still screen none would come until the next touch)
  void _soon() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _say(String en, String mr) {
    final c = widget.nav.currentContext;
    if (c != null && c.mounted) toast(c, bi(en, mr), bad: true);
  }

  Future<void> _go() async {
    final l = ScanLink.i;
    final cap = l.code.isNotEmpty, tap = l.tap;
    if (_busy || !mounted || (!cap && tap == null)) return;
    final s = SessionScope.read(context);
    if (s.stage != Stage.ready && s.stage != Stage.pickSite) return; // signed out, opening, no network: it waits
    if (widget.lock?.closed == true) return; // the lock first (its listener calls again)
    // (3.196.0) a notification of the one engine (t 'n'): its module's site; the app's / the Portal's own: no site to open
    final nMod = !cap && tap!.t == 'n' ? (tap.m.isEmpty ? 'mechanical' : tap.m) : 'mechanical';
    final noSite = !cap && tap!.t == 'n' && const {'app', 'portal', 'falcon'}.contains(nMod);
    final want = cap ? l.site : (noSite ? '' : tap!.site), key = cap ? l.code : 'tap|${tap!.t}|${tap.id}|${tap.call}|${tap.nid}';
    void drop() => cap ? l.done() : l.tapDone();
    bool hasMod(SiteChoice x) => nMod == 'hr' ? (x.module('hr') != null || x.module('hrme') != null) : x.module(nMod) != null;
    if (want.isNotEmpty && s.site?.code != want && !(nMod == 'hr' && s.hrOnly)) {
      final has = s.sites.any((x) => x.code == want && hasMod(x));
      if (!has || _switchedFor == key) {
        drop();
        if (cap) {
          _say(has ? 'Site $want could not be opened – open it and scan the QR code again.' : 'This QR code is for site $want – that site is not given to you.',
              has ? '$want site उघडली नाही – ती उघडा आणि QR code पुन्हा scan करा.' : 'हा QR code $want site चा आहे – ती site तुम्हाला दिलेली नाही.');
        } else {
          _say('Site $want could not be opened – open it from Home (Change site).', '$want site उघडली नाही – Home वरून (Change site) ती उघडा.');
        }
        return;
      }
      _switchedFor = key;
      _busy = true;
      // (a screen of the site before is not left open under the other site's – as "Change site" on Home)
      widget.nav.currentState?.popUntil((r) => r.isFirst);
      try {
        await s.chooseSite(want); // (the opening screen, then the app at that site)
      } finally {
        _busy = false;
      }
      _soon();
      return;
    }
    if (s.stage != Stage.ready) return; // Which site (no site written in it): he picks his site first
    final nav = widget.nav.currentState;
    if (nav == null) return;
    // (3.196.0) a notification of the one engine: its exact place (core/notes.dart, screens/notes_screens.dart) – read only once it opened
    if (!cap && tap!.t == 'n') {
      l.tapDone();
      await _note(s, nav, tap, nMod);
      return;
    }
    // (3.173.0) every link here is Vehicle's (a photo for an entry, approvals, a missed call, the Smart Log Book, a ring): on the site
    // home, Vehicle is opened under the page – Back from it lands on Vehicle's Home, as before
    if (s.siteHome && s.modPick == null) s.pickModule('mechanical');
    if (cap) {
      final code = l.code;
      l.done();
      await nav.push(MaterialPageRoute<void>(builder: (_) => CaptureScreen(code: code)));
      return;
    }
    l.tapDone();
    switch (tap!.t) {
      case 'cr':
        await nav.push(MaterialPageRoute<void>(builder: (_) => const ApprovalsScreen()));
      case 'missed':
        await nav.push(MaterialPageRoute<void>(builder: (_) => const CallPickScreen()));
      case 'vl':
        // (3.132.0) the Smart Log Book's message: GPS off / not seen → Live Tracking (with its access); a vehicle handed to him → his
        // Smart Log Book (Accept / Refuse there)
        if (tap.id == 'vtrack' && s.canSee('Live Tracking')) {
          await nav.push(MaterialPageRoute<void>(builder: (_) => const LiveTrackingScreen()));
        } else if (tap.id != 'vtrack' && s.canSmartLb) {      // (3.143.0) the Smart Log Book's own access
          await nav.push(MaterialPageRoute<void>(builder: (_) => const SmartLogBookScreen()));
        }
      case 'ring':
        // Answer on the notification: the ring that comes (or is there) is answered; only looking: its own ring screen
        if (tap.answer) {
          final r = s.rtc;
          if (r != null && r.ring?.call == tap.call) {
            unawaited(r.accept());
          } else {
            Rtc.autoAnswer = tap.call;
            Rtc.autoAt = DateTime.now().millisecondsSinceEpoch;
          }
        }
        unawaited(s.liveTick());
    }
  }

  /* (3.196.0) WHERE A NOTIFICATION OF THE ONE ENGINE OPENS – its module's own screen at its site; the record's own list where the screen
   * has no single record page. A place he may not open (no access) is never opened: the module's own server checks the record anyway.
   * "Read" only after the screen is on (Notes.opened); a screen that cannot be built: the Notification Centre, nothing marked. */
  Future<void> _note(Session s, NavigatorState nav, PushTap t, String mod) async {
    Widget? page;
    final p = t.p, ev = t.ev;
    HrAsk hr() => (body) => hrAsk(s, body);
    /* (3.257.0 – his words of 26-12-2026: "pop up ala, mark attendace kel ki … home page war yeyla haway, in out jithun kel jat tithe") the reminder's "Mark Attendance": HR's Home, where the circle of IN / OUT is.
     * HR's Home on the screen already: it comes to its first page and reads his day; anything else on the screen (Vehicle, the site home, a leave half written): HR's Home over it – Back returns to it, nothing
     * is lost. A punch being sent this moment is never disturbed. */
    if (mod == 'hr' && (p == 'home' || p == 'post')) {
      if (AttendSender.going.isNotEmpty || hrSite(s) == null || hrModule(s) == null) return;
      if (const {'post', 'wish', 'praise'}.contains(ev)) {
        Cheer.i.again(); // (3.265.0) a message to everybody, a thanks: it opens over Home by itself
      } else {
        AttendRemind.came = DateTime.now();
      }
      var there = false;
      nav.popUntil((r) => r.settings.name != kMyAttendance);
      nav.popUntil((r) {
        there = r.settings.name == kHrHome || (r.isFirst && s.showHr);
        return true; // (only looked at – nothing is closed)
      });
      if (there) {
        AttendRemind.home.value++;
      } else {
        await openAttendanceOver(nav);
        AttendRemind.marked.value++; // the page under it reads his day again
      }
      return;
    }
    switch (mod) {
      case 'mechanical':
        if (s.siteHome && s.modPick != 'mechanical') s.pickModule('mechanical');
        if (p == 'slb' && s.canSmartLb) {
          page = const SmartLogBookScreen();
        } else if (p == 'vtrack' && s.canSee('Live Tracking')) {
          page = const LiveTrackingScreen();
        } else {
          page = const ApprovalsScreen();
        }
      case 'hr':
        if (s.siteHome && s.modPick != 'hr') s.pickModule('hr');
        if (hrSite(s) == null || hrModule(s) == null) break;
        page = switch (p) {
          'approvals' => hro.ApprovalsScreen(ask: hr()),
          'leave' => LeaveScreen(ask: hr()),
          // (3.198.0) his own request – My Requests, the request itself open (a leave, a day set right, a punch from outside)
          'requests' => ev.contains('regularize')
              ? MyRequestsScreen(ask: hr(), type: 'reg', openId: t.id)
              : ev.contains('outside')
                  ? MyRequestsScreen(ask: hr(), type: 'outside', openId: t.id)
                  : ev.contains('leave') && !ev.contains('extra')
                      ? MyRequestsScreen(ask: hr(), type: 'leave', openId: t.id)
                      : ev == 'req_back_special' || ev == 'req_back_bank'
                          ? MyRequestsScreen(ask: hr()) // (3.274.0) a question about his emergency request / bank change – on top
                          : const NotesScreen(),
          'documents' => MyDocsScreen(ask: hr()),
          'policies' => CompanyPoliciesScreen(ask: hr()),
          'attendance' => AttendMonthScreen(ask: hr()),
          'alerts' => const AttendAlertsScreen(), // (3.256.0) what the reminder needs on this phone (HR: "Remind them to fix")
          'slip' => SalarySlipsScreen(ask: hr()),
          'assets' when ev == 'asset_given' => MyAssetsScreen(ask: hr(), openGive: t.id), // (3.258.0) given to him: "Have you received it?" (lost / not received – the HR office's, on the web)
          'money' => MyMoneyScreen(ask: hr()), // (3.275.0) a salary adjustment, a loan HR entered – his own yes
          'loan' => MyLoansScreen(ask: hr(), openId: t.id), // (3.258.0) his loan / salary advance: a question, approved, paid …
          // (3.262.0) My Work: his duties / a task given to him · 'team' – a task done, to accept, or who is missing · 'sum' – yesterday, all sites
          'work' when ev == 'work_summary' => WorkSummaryScreen(ask: hr(), day: t.id),
          'work' when ev == 'work_missing' => TeamWorkScreen(ask: hr(), day: t.id),
          'work' when ev == 'work_task_done' => MyTasksScreen(ask: hr(), given: true, task: int.tryParse(t.id) ?? 0),
          'work' => MyTasksScreen(ask: hr(), task: int.tryParse(t.id) ?? 0),
          'chat' => ChatScreen(ask: hr(), id: int.tryParse(t.id) ?? 0), // (3.265.0) a message: the conversation itself
          'bday' => t.id.isEmpty ? BdayScreen(ask: hr()) : BdaysScreen(ask: hr()), // (3.265.0)
          'team' => MyTeamScreen(ask: hr()), // (3.226.0) a person now reports to him (rcl-hr: his reporting person changed)
          // (3.232.0) an employee told HR his attendance is tied to another phone (rcl-hr myAskHr) – the HR office's Release phone; the server
          // checks who may release it
          'phones' => hro.ReleasePhoneScreen(ask: hr()),
          // (3.232.0 – his words: "BELL ICON … ONE PAGE") anything else of HR: the ONE Notification Centre (a work place is given on the web)
          _ => const NotesScreen(),
        };
      case 'store' || 'purchase' || 'engineering':
        if (s.siteHome) s.pickModule(mod); // its own Home – where its lists and approvals are
      default:
        page = const NotesScreen();
    }
    if (page == null) {
      if (mod == 'hr' || mod == 'store' || mod == 'purchase' || mod == 'engineering') {
        if (t.nid.isNotEmpty) unawaited(Notes.i.opened(t.nid)); // its module's Home is open
      } else {
        unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())));
      }
      return;
    }
    // (3.258.0) a page of HR stands under HR's own look here too (its paper, its dark) – as from its menu
    unawaited(nav.push(mod == 'hr' && page is! NotesScreen ? hrRoute<void>(page) : MaterialPageRoute<void>(builder: (_) => page!)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (t.nid.isNotEmpty) unawaited(Notes.i.opened(t.nid));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context); // (rebuilt when the session changes: the sign-in, the site, ready)
    if ((ScanLink.i.code.isNotEmpty || ScanLink.i.tap != null) && (s.stage == Stage.ready || s.stage == Stage.pickSite)) _soon();
    return widget.child;
  }
}
