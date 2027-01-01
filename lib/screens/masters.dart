/* MACHINERY (Home → Machinery) – the web's "Master" group in the app's own screens (3.4.0): Asset Master, Vendor Master,
 * Vendor BOQ, Vehicle Compliance and Log Book Format, each by his access (as the web's menu: Master, Vendor Master, Vendor BOQ,
 * Vehicle Compliance; Log Book Format = Master; 3.132.0: Driver Master). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../core/session.dart';
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/design.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'boq.dart';
import 'compliance.dart';
import 'lb_formats.dart';
import 'slb_admin.dart' show openDriverMaster;
import 'machinery.dart';
import 'vendors.dart';
import '../ui/ask_bot.dart';

class MasterPage {
  const MasterPage(this.en, this.mr, this.sub, this.pic, this.perm, this.color, this.open);
  final String en, mr, sub, pic, perm;
  final Color color;
  final Future<void> Function(BuildContext) open;
}

final kMasterPages = [
  MasterPage('Asset Master', 'ॲसेट मास्टर', 'Every machinery: works on, standards, vendor, status, papers', 'tractor', 'Master', C.greenSoft, openAssetMaster),
  MasterPage('Vendor Master', 'व्हेंडर मास्टर', 'Owners of the assets: GST, PAN, bank', 'office_building', 'Vendor Master', C.blueSoft, openVendors),
  MasterPage('Vendor BOQ', 'व्हेंडर BOQ', 'Rate contracts, amendments, rate check', 'receipt', 'Vendor BOQ', C.purpleSoft, (c) => openBoq(c)),
  MasterPage('Vehicle Compliance', 'वाहन कागदपत्रे', 'Tax, PUC, Permit, Fitness, Insurance – renew', 'shield', 'Vehicle Compliance', C.amberSoft, openCompliance),
  // (3.132.0, Mechanical update-263) the Smart Log Book's drivers and operators – its own access "Driver Master"
  MasterPage('Driver Master', 'ड्रायव्हर मास्टर', 'Drivers and operators: mobile, licence, the phone sign-in', 'clipboard', 'Driver Master', C.purpleSoft, openDriverMaster),
  MasterPage('Log Book Format', 'लॉगबुक फॉरमॅट', 'The print format of each machinery\'s Log Book', 'notebook', 'Master', C.slateSoft, openLbFormats),
];

List<MasterPage> mastersOf(Session s) => kMasterPages.where((p) => s.canSee(p.perm)).toList();

Future<void> openMasters(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MastersScreen()));

class MastersScreen extends StatelessWidget {
  const MastersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final list = mastersOf(s);
    return Scaffold(
      appBar: moduleBar(context, Tone.machinery, en: 'Machinery', mr: 'यंत्रे', pic: 'tractor', line: s.siteName, actions: withAsk()),      // (3.97.0, his design 2)
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 30), children: [      // (the site is on the band)
        if (list.isEmpty) const EmptyState('Nothing here for you yet', 'Ask the Admin for access to Master.', pic: 'tractor'),
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Press(
              key: Key('mp-${p.en}'),
              onTap: () {
                HapticFeedback.selectionClick();
                p.open(context);
              },
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(width: 62, height: 62, decoration: BoxDecoration(color: fillOf(p.color), borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: Pic(p.pic, size: 44)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    TwoLang(p.en, p.mr, size: 17, weight: FontWeight.w600),
                    const SizedBox(height: 2),
                    Text(p.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.muted)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: C.faint),
              ]),
            ),
          ),
      ]),
    );
  }
}
