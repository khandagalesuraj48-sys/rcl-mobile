/* Small pieces every screen uses: the 3D pictures, a card that sinks a little when pressed, a section title, a pill, empty /
 * error states, the loading shimmer, toast and "Are you sure?". */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as mat show Text;

import '../core/api.dart';
import '../core/ds.dart';
import 'goo_toast.dart';
import 'help.dart';
import 'theme.dart';
import 't.dart';
import 'motion.dart';
import 'skeleton.dart';

/// (UI V3) The sign of a thing, by the name the pages have always used for it: one family of thin gold outlines (the coloured 3D pictures of before are gone).
class Pic extends StatelessWidget {
  const Pic(this.name, {super.key, this.size = 40, this.color});
  final String name;
  final double size;
  final Color? color;
  static const signs = <String, IconData>{
    'articulated_lorry': Icons.fire_truck_outlined, 'bar_chart': Icons.bar_chart_outlined, 'bell': Icons.notifications_outlined, 'building_construction': Icons.precision_manufacturing_outlined, 'bus': Icons.directions_bus_outlined, //
    'calendar': Icons.calendar_month_outlined, 'camera': Icons.photo_camera_outlined, 'clipboard': Icons.assignment_outlined, 'construction': Icons.construction_outlined, 'delivery_truck': Icons.local_shipping_outlined, //
    'fuel_pump': Icons.local_gas_station_outlined, 'gear': Icons.settings_outlined, 'hammer_and_wrench': Icons.handyman_outlined, 'inbox_tray': Icons.move_to_inbox_outlined, 'ledger': Icons.receipt_long_outlined, //
    'left-right_arrow': Icons.swap_horiz_rounded, 'locked_with_key': Icons.lock_outlined, 'mobile_phone': Icons.smartphone_outlined, 'motorcycle': Icons.two_wheeler_outlined, 'notebook': Icons.menu_book_outlined, //
    'office_building': Icons.apartment_outlined, 'oil_drum': Icons.propane_tank_outlined, 'outbox_tray': Icons.outbox_outlined, 'package': Icons.inventory_2_outlined, 'pickup_truck': Icons.fire_truck_outlined, //
    'receipt': Icons.receipt_outlined, 'robot': Icons.support_agent_outlined, 'round_pushpin': Icons.location_on_outlined, 'shield': Icons.shield_outlined, 'sport_utility_vehicle': Icons.directions_car_outlined, //
    'tractor': Icons.agriculture_outlined, 'wrench': Icons.build_outlined,
  };
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: Icon(signs[name] ?? Icons.category_outlined, size: size > 56 ? size * .6 : size * .8 < 20 ? size : size * .8, color: color ?? C.gold));
}

/// (UI V3) Cards of one height a row – as tall as the tallest needs (long names, big letters), never cut.
class EvenGrid extends StatelessWidget {
  const EvenGrid({super.key, this.columns = 2, this.gap = 8, required this.children});
  final int columns;
  final double gap;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var c = 0; c < columns; c++) ...[if (c > 0) SizedBox(width: gap), Expanded(child: i + c < children.length ? children[i + c] : const SizedBox.shrink())],
            ]),
          ),
        ],
      ]);
}

/// English with the Marathi under it.
class TwoLang extends StatelessWidget {
  const TwoLang(this.en, this.mr, {super.key, this.color, this.size = 16, this.weight = FontWeight.w600, this.align = CrossAxisAlignment.start});
  final String en, mr;
  final Color? color;
  final double size;
  final FontWeight weight;
  final CrossAxisAlignment align;
  @override
  Widget build(BuildContext context) {
    final inBar = context.findAncestorWidgetOfExactType<AppBar>() != null; // (UI V3) a page's name in a bar with many signs: on two lines rather than cut
    final color = this.color ?? (inBar ? Colors.white : C.ink); // (3.266.0) the title of a page: white on the royal bar
    return Column(crossAxisAlignment: align, mainAxisSize: MainAxisSize.min, children: [
        Text(en, mr: mr, maxLines: inBar ? 2 : 1, softWrap: true, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: inBar && size > 18 ? 18 : px(size), fontWeight: weight, color: color, height: 1.2)),
        if (mr.isNotEmpty) MrLine(mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'NotoDeva', fontSize: px(size - 3), color: color.withValues(alpha: .72), height: 1.3)),
      ]);
  }
}

/// A card that sinks a little under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, this.onTap, this.radius = 22, this.color = C.card, this.border, this.shadow = true, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color color;
  final Color? border;
  final bool shadow;
  final EdgeInsetsGeometry? padding;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: _down ? .93 : 1, // (3.122.0) a press that is seen: deeper, and it springs back
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: Container(
          decoration: BoxDecoration(
            color: fillOf(widget.color),
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: widget.border ?? C.line.withValues(alpha: .7)),
            boxShadow: widget.shadow ? softShadow(.05) : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(widget.radius),
              splashColor: Theme.of(context).colorScheme.primary.withValues(alpha: .22), // (3.122.0) the wave from the finger, clearly seen
              highlightColor: Theme.of(context).colorScheme.primary.withValues(alpha: .06),
              onTap: widget.onTap,
              onHighlightChanged: widget.onTap == null ? null : (v) => setState(() => _down = v),
              child: Padding(padding: widget.padding ?? EdgeInsets.zero, child: widget.child),
            ),
          ),
        ),
      );
}

/// "Modules ………… View All ›"
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.en, {super.key, this.mr = '', this.action, this.onAction, this.trailing});
  final String en, mr;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 10), // (3.31.0) the title on the same edge as the cards
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: TwoLang(en, mr, size: 20, weight: FontWeight.w600)),
          if (trailing != null) trailing!,
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: C.brandInk, padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Text(action!, style: const TextStyle(fontWeight: FontWeight.w600)), const Icon(Icons.chevron_right_rounded, size: 22)]),
            ),
        ]),
      );
}

/// A small rounded label (60 L, Day, Admin …).
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = C.greenDark, this.bg = C.greenSoft, this.icon, this.big = false});
  final String text;
  final Color color, bg;
  final IconData? icon;
  final bool big;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: big ? 14 : 10, vertical: big ? 8 : 4),
        decoration: BoxDecoration(color: fillOf(bg), borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: big ? 18 : 14, color: color), const SizedBox(width: 4)],
          Flexible(child: Text(text, style: TextStyle(fontSize: big ? 18 : 13, fontWeight: FontWeight.w600, color: color))),
        ]),
      );
}

/// Nothing to show (yet).
class EmptyState extends StatelessWidget {
  const EmptyState(this.title, this.sub, {super.key, this.pic = 'clipboard', this.action, this.onAction});
  final String title, sub, pic;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        child: Column(children: [
          Opacity(opacity: .9, child: Pic(pic, size: 76)),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: C.muted, height: 1.35)),
          if (action != null) ...[const SizedBox(height: 16), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(160, 48)), onPressed: onAction, child: Text(action!))],
        ]),
      );
}

/// A line on a coloured strip (stock after this issue, a server refusal).
class InfoLine extends StatelessWidget {
  const InfoLine(this.text, {super.key, this.bad = false, this.icon, this.help = true});
  final String text;
  final bool bad;
  final IconData? icon;

  /// (3.16.0) a red message has "Help": what is wrong and what to do (the web's help in every "Nothing saved" box).
  final bool help;
  @override
  Widget build(BuildContext context) {
    final sent = this.bad && Api.isGood(text.split('\n').first);      // (update-114) sent for verification: green, not an error
    final bad = this.bad && !sent;
    return Container(
        margin: const EdgeInsets.only(top: 14),
        padding: EdgeInsets.fromLTRB(14, 12, 14, bad && help ? 2 : 12),
        decoration: BoxDecoration(color: bad ? C.redSoft : C.greenSoft, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(sent ? Icons.hourglass_top_outlined : icon ?? (bad ? Icons.error_outline_rounded : Icons.local_gas_station_outlined), size: 20, color: bad ? C.red : C.greenDark),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(fontSize: 14, height: 1.35, color: bad ? C.red : C.greenDark, fontWeight: FontWeight.w500))),
          ]),
          if (bad) RetryLink(text: text),
          if (bad && help) FixHelpLink(text),
        ]),
      );
  }
}

/// (3.256.0 – his order of 26-12-2026: "error असल्यास retry option दे") "Try again" under an error that passes – no answer, the internet, the server busy: it reads the page as
/// pulling it down does (the RefreshIndicator around it) or calls [onRetry]. A refusal by a rule has none: asking again would say the same.
class RetryLink extends StatefulWidget {
  const RetryLink({super.key, this.text, this.onRetry});
  final String? text;
  final Future<void> Function()? onRetry;
  static final _passes = RegExp(r'busy|try again|no internet|no network|did not answer|network|gateway|timed? ?out', caseSensitive: false);
  @override
  State<RetryLink> createState() => _RetryLinkState();
}

class _RetryLinkState extends State<RetryLink> {
  bool _on = false;
  @override
  Widget build(BuildContext context) {
    final go = widget.onRetry ?? (RetryLink._passes.hasMatch(widget.text ?? '') ? context.findAncestorWidgetOfExactType<RefreshIndicator>()?.onRefresh : null);
    if (go == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('retry'),
        style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
        onPressed: _on
            ? null
            : () async {
                setState(() => _on = true);
                try {
                  await go();
                } catch (_) {/* the page says its own error */} finally {
                  if (mounted) setState(() => _on = false);
                }
              },
        icon: _on ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh_rounded, size: 18),
        label: Text('Try again', mr: 'पुन्हा प्रयत्न करा', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// (update-114) The server sent the entry for verification (it is saved when it is approved).
bool isSent(Object e) => e is ApiError && e.code == 'sent';

/// (3.1.7) A NEW entry that got no answer (no network): may it be kept on the phone and sent by itself later? true = yes.
Future<bool> offerKeep(BuildContext context, Object e) async {
  if (e is! ApiError || !e.noConnection || e.rid.isEmpty) return false;
  return ask(context, 'No network', bi('Keep this entry on this phone? It is sent by itself when the network is back – you see it in Me → Waiting on this phone until then.',
      'ही एन्ट्री फोनवर ठेवायची? नेटवर्क आल्यावर ती आपोआप पाठवली जाईल – तोपर्यंत Me → Waiting on this phone मध्ये दिसेल.'), yes: 'Keep it');
}

/// Grey boxes that shine while the numbers are coming. (3.203.0) One block of the app's Skeleton loading (ui/skeleton.dart): the
/// colours of the screen's theme (light / dark), still when the phone asks for less motion, still after 30 seconds.
class Shimmer extends StatelessWidget {
  const Shimmer({super.key, this.height = 80, this.radius = 20, this.width});
  final double height, radius;
  final double? width;
  @override
  Widget build(BuildContext context) => Skeleton.box(height: height, width: width, radius: radius);
}

/// A short message – (3.83.0) at the top of the screen, as a gooey drop (goo_toast.dart); before: a bar at the bottom.
void toast(BuildContext context, String msg, {bool bad = false}) {
  if (Api.isGood(msg)) bad = false;      // (14-10-2026 / update-114) sent for approval / verification: not a fault
  if (!context.mounted) return;
  // (3.16.0) a red message has "Help" – what is wrong and what to do (the web's help card under every red message)
  final nav = bad ? Navigator.maybeOf(context, rootNavigator: true) : null;
  gooToast(context, msg,
      color: bad ? C.red : C.ink,
      stay: Duration(seconds: bad ? 6 : 3),
      action: nav == null ? null : tr('Help'),
      onAction: nav == null
          ? null
          : () {
              if (nav.mounted) showFixHelp(nav.context, msg);
            });
}

/// (3.203.0 – his brief "Android Compatibility": nothing under the navigation bar) EVERY BOTTOM SHEET OF THE APP. Its content keeps
/// clear of the gesture line / the three buttons on every Android version (the app is edge-to-edge – ui/sys_bars.dart); its own
/// background still reaches the bottom edge. Flutter's own `useSafeArea` keeps a sheet clear of the top and the sides only – never
/// of the bottom. With the keyboard open the bar's room is 0 (the keyboard covers it); a sheet that pads itself by the insets is not
/// padded twice (SafeArea takes them away for what is inside it).
Future<T?> showSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  Color? backgroundColor,
  bool? showDragHandle,
  ShapeBorder? shape,
  bool isDismissible = true,
  bool enableDrag = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      backgroundColor: backgroundColor,
      showDragHandle: showDragHandle,
      shape: shape,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      builder: (c) => SafeArea(top: false, left: false, right: false, child: builder(c)),
    );

String errText(Object e) => e is ApiError ? e.toString() : 'Something went wrong – please try again.';

/// "Are you sure?" – Yes returns true.
/// [plain] (3.24.0): a text shown as it is above [body] – never turned into the chosen language (an update's "what is new", written
/// in English, मराठी and हिंदी).
Future<bool> ask(BuildContext context, String title, String body, {String yes = 'Yes', String no = 'Cancel', bool danger = false, String plain = ''}) async =>
    await popDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (plain.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 14), child: mat.Text(plain, key: const Key('ask-plain'), style: const TextStyle(fontSize: 16, height: 1.45, color: C.ink))),
          Text(body, style: const TextStyle(fontSize: 16, height: 1.4)),
          if (askNeedsHelp('$title $yes $body')) FixHelpLink(body, color: Theme.of(context).colorScheme.primary), // (3.16.0) the web's help in such a question
        ]),
        actions: [
          TextButton(key: const Key('ask-no'), onPressed: () => Navigator.pop(c, false), child: Text(no)),
          FilledButton(key: const Key('ask-yes'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46), backgroundColor: danger ? C.badFill : C.brand), onPressed: () => Navigator.pop(c, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;

/// (3.2.0) A question with a box to write in (a remark, a reason, an answer) – null when Cancel. [needed]: it must be written
/// ([neededMsg] is said when it is empty). [body]: what the question is about, shown above the box.
Future<String?> askNote(BuildContext context, String title, {List<Widget> body = const [], String label = '', String ok = 'OK', bool needed = true, String neededMsg = 'Write it first.', bool danger = false, int max = 300}) {
  final c = TextEditingController();
  String err = '';
  return popDialog<String>(
    context: context,
    builder: (dc) => StatefulBuilder(
      builder: (dc, set) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ...body,
          if (body.isNotEmpty) const SizedBox(height: 12),
          if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          TextField(key: const Key('note-box'), controller: c, maxLines: 3, minLines: 2, maxLength: max, autofocus: true, decoration: InputDecoration(errorText: err.isEmpty ? null : tr(err))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dc), child: const Text('Cancel')),
          FilledButton(
            key: const Key('note-ok'),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 46), backgroundColor: danger ? C.badFill : C.brand),
            onPressed: () {
              final v = c.text.trim();
              if (needed && v.isEmpty) {
                set(() => err = neededMsg);
                return;
              }
              Navigator.pop(dc, v);
            },
            child: Text(ok),
          ),
        ],
      ),
    ),
  );
}

/// (3.2.0) "Are you sure?" with what it is about as lines (Yes returns true).
Future<bool> askLines(BuildContext context, String title, List<String> lines, {String note = '', String yes = 'Yes', bool danger = false}) async =>
    await popDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final l in lines) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $l', style: const TextStyle(fontSize: 14, height: 1.35))),
          if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note, style: const TextStyle(fontSize: 14, color: C.muted, height: 1.4))),
          if (askNeedsHelp('$title $yes ${lines.join(' ')} $note')) FixHelpLink([...lines, note].where((x) => x.isNotEmpty).join('\n'), color: Theme.of(context).colorScheme.primary),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(key: const Key('ask-yes'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46), backgroundColor: danger ? C.badFill : C.brand), onPressed: () => Navigator.pop(c, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;

/// (3.209.0, 12-12-2026 – his words with a picture of the web's Log Book: "ya madhe am pn dakhaw time format asel tr am pm yeyla haway"; his
/// answers: the box as it is, the time chosen written under it as 09:30 AM; every time box of the ERP) a time of 24 hours as 12 hours:
/// '13:30' → '01:30 PM', '00:15' → '12:15 AM'; '' when it is not a time.
String ampm(String v) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(v.trim());
  if (m == null) return '';
  final h = int.parse(m.group(1)!);
  if (h > 23) return '';
  return '${(h % 12 == 0 ? 12 : h % 12).toString().padLeft(2, '0')}:${m.group(2)} ${h < 12 ? 'AM' : 'PM'}';
}

/// A time box with its time written under it as 09:30 AM – nothing under it while it is empty; the box, its value and what is saved are as
/// before. Every time box of the app goes in one (a NEW one too). `fill`: the box keeps the whole width it is given (in an Expanded, a list);
/// false: its own width (a button by itself).
class AmPm extends StatelessWidget {
  final Widget box;
  final String time;
  final bool fill;
  const AmPm(this.box, this.time, {this.fill = true, super.key});
  @override
  Widget build(BuildContext context) {
    final s = ampm(time);
    if (s.isEmpty) return box;
    return Column(crossAxisAlignment: fill ? CrossAxisAlignment.stretch : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      box,
      Padding(padding: const EdgeInsets.only(top: DS.s1, left: DS.s1), child: mat.Text(s, key: const Key('ampm'), style: const TextStyle(fontSize: DS.fsSm, fontWeight: FontWeight.w600, color: C.green))),
    ]);
  }
}
