/// THE BAR AT THE FOOT (UI V3, 31-12-2026 – his brief: "one floating capsule with equal touch areas … a navy selected pill with pale gold outline icon and white label … no gold wave or oversized centre bump"): the Lion · Home · Menu
/// as before – the same places, the same presses; it floats over the page on the one floating material (ui/float_bar.dart). The phone's own buttons or line stand below it.
library;

import 'package:flutter/material.dart';

import 'float_bar.dart';
import 'tokens.dart';
import 'type.dart';

class HillItem {
  const HillItem(this.key, this.icon, this.name, {this.pic, this.dot = false, this.dotKey, this.count = 0});
  final String key, name;
  final IconData icon;

  /// (3.269.0) a round picture in place of the sign (the Lion)
  final String? pic;
  final bool dot;

  /// how many are unread (shown on its sign)
  final int count;
  final String? dotKey;
}

class HillBar extends StatelessWidget {
  const HillBar({super.key, required this.items, required this.at, required this.onTap});
  final List<HillItem> items;
  final int at;
  final void Function(int) onTap;

  /// what a page leaves free at its end so that its last row stands clear of the bar (the phone's own foot comes on top)
  static const room = FloatBar.height + FloatBar.gap * 2;

  static Widget _face(String pic) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(shape: BoxShape.circle, color: C.brandDeep, border: Border.all(color: C.track)),
        child: ClipOval(child: Transform.scale(scale: 1.22, child: Image.asset(pic, fit: BoxFit.cover, alignment: const Alignment(-.12, -.06)))),
      );

  @override
  Widget build(BuildContext context) => FloatBar(
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: FloatItem(
                key: Key(items[i].key),
                on: i == at,
                label: items[i].count > 0 ? '${items[i].name}, ${items[i].count}' : items[i].name,
                onTap: () => onTap(i),
                sign: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                  if (items[i].pic != null) _face(items[i].pic!) else Icon(items[i].icon, size: 24, color: i == at ? C.goldOnBrand : C.muted),
                  if (items[i].dot) Positioned(right: -3, top: -2, child: Container(key: items[i].dotKey == null ? null : Key(items[i].dotKey!), width: 10, height: 10, decoration: BoxDecoration(color: C.badFill, shape: BoxShape.circle, border: Border.all(color: C.card, width: 1.5)))),
                  if (items[i].count > 0) Positioned(left: 14, top: -7, child: _count(items[i])),
                ]),
                name: items[i].name,
              ),
            ),
        ]),
      );

  static Widget _count(HillItem x) => Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: C.badFill, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.card, width: 1.5)),
        child: Text(x.count > 99 ? '99+' : '${x.count}', key: Key('${x.key}-n'), style: Ty.nav.copyWith(color: Colors.white, height: 1.2)),
      );
}
