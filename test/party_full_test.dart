/* (3.203.0, Mechanical update-325) the party billed the full work done WITHOUT the debit – the app's bill (core/bill.dart mbTotals, billHtml,
 * taxInvoiceHtml) as the web's: his approved picture (work done 1,00,000, debit 10,000, GST 18%, TDS 2% → the party's bill 1,16,000, Other
 * debit 10,000 – since Mechanical update-385 the diesel has no GST –, the party gets 1,06,000). Made-up figures only. */
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/bill.dart';

void main() {
  Map<String, dynamic> mk(bool pFull, {num c = 0}) => mbTotals({
        'company': 'Test Co',
        'vendor': {'name': 'PF Vendor'},
        'C': c,
        'cReason': c != 0 ? 'test' : '',
        'round': true,
        'pFull': pFull,
        'billNo': '9',
        'from': '2026-10-01',
        'to': '2026-10-31',
        'billDate': '2026-11-02',
        'machines': [
          {'no': 'PF-1', 'type': 'Tipper', 'name': 'Tipper', 'amount': 100000, 'excessAmt': 10000, 'gstPct': 18, 'tdsPct': 2, 'lines': [{'unit': 'Days', 'qty': 31, 'rate': 3225.81, 'amount': 100000}]}
        ],
      });
  String words(String h) => h.replaceAll(RegExp(r'<style>[\s\S]*?</style>'), '').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll(RegExp(r'\s+'), ' ');

  test('not chosen: the bill exactly as before', () {
    final b = mk(false);
    expect([b['D'], b['E'] + b['F'], b['H'], b['I'], b['K'], billPf(b), billPay(b)], [90000, 16200, 1800, 104400, 104400, false, 104400]);
    expect(b.containsKey('L') || b.containsKey('M') || b.containsKey('cmp'), isFalse);
  });

  test('without the debit: D = A, GST and TDS on A, I 1,16,000; (3.271.0, update-387) Other debit 11,600 = the difference of the two nets; the party gets 1,04,400', () {
    final b = mk(true);
    expect([b['A'], b['B'], b['D'], b['E'] + b['F'], b['G'], b['H'], b['I']], [100000, 10000, 100000, 18000, 118000, 2000, 116000]);
    expect([b['L'], b['M'], b['K'], billPf(b), billPay(b)], [11600, 104400, 104400, true, 104400]);
    final t = words(billHtml(b));
    expect(t, contains('Net Work Done Amount D = A (the party\'s bill, without the debit) >>> 1,00,000'));
    expect(t, contains('not taken off in the party\'s bill – in L below (10,000)'));
    expect(t, contains('L Less – Other debit >>>'));
    expect(t, contains('− 11,600'));
    expect(t, contains('M Net Payable M = (I-L) >>>> 1,04,400'));
    expect(t, contains('Net (I = G − H) 1,04,400 1,16,000 11,600'));
    final old = {...b, 'cmp': {'D': 90000, 'E': 8100, 'F': 8100, 'G': 106200, 'H': 1800, 'I': 104400}, 'L': 11600, 'M': 104400}..remove('pOnce'); // saved before: its own figures and words
    expect(words(billHtml(old)), allOf(contains('GST 18% (E + F) 16,200 18,000 1,800'), contains('M Net Payable M = (I-L) >>>> 1,04,400')));
    final tx = words(taxInvoiceHtml(b));
    expect(tx, contains('Total Amount Before Tax 1,00,000'));
    expect(tx, contains('Basic Value 1,00,000'));
    expect(tx.contains('Less:'), isFalse, reason: 'the party\'s own invoice – no "Less" line');
    expect(words(debitNoteHtml(b)), contains('in line L of the Abstract of Bill'));
  });

  test('with a debit note: K = M − J; chosen but no debit at all: as before', () {
    final b = mk(true)..['dns'] = [{'id': 'DN-1', 'no': 'DN-1', 'total': 400}];
    mbTotals(b);
    expect([b['J'], b['K']], [400, 104000]);
    expect(words(billHtml(b)), contains('Balance Payable K = (M-J)'));
    final nd = mbTotals({'company': 'Test Co', 'vendor': {'name': 'PF Vendor'}, 'C': 0, 'round': true, 'pFull': true, 'machines': [{'no': 'PF-1', 'amount': 100000, 'excessAmt': 0, 'gstPct': 18, 'tdsPct': 2, 'lines': []}]});
    expect([nd['D'], nd['I'], billPf(nd)], [100000, 116000, false]);
  });
}
