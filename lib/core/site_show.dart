/* (3.189.0, his words of 04-12-2026: "application madhe s1 as dakhwat aahe fix kr tith vtr disu de") A SITE'S SHORT NAME – set by the
 * Super Admin in the Portal (Sites → Edit details → Short name, the Portal's step 19; his pick "a" of 01-12-2026: S1 → "VTR") – is
 * what the app SHOWS where it showed the site's code. The code itself never changes: every call, every key on the phone, every
 * module's rows keep it (S1). Known for the person's own sites (the Portal's list `siteShort`); a site that is not his, or that has
 * no short name, shows its code as before. */
class SiteShow {
  SiteShow._();
  static final Map<String, String> _short = {};

  /// The person's sites as the Portal gave them (code → short name); called whenever the session's list of sites is set.
  static void take(Iterable<({String code, String short})> sites) {
    _short.clear();
    for (final s in sites) {
      if (s.code.isNotEmpty && s.short.trim().isNotEmpty) _short[s.code] = s.short.trim();
    }
  }

  /// What is shown for [code]: its short name, or the code itself.
  static String of(Object? code) {
    final c = '${code ?? ''}';
    return _short[c] ?? c;
  }
}

/// What is shown for a site's [code] – its short name from the Portal, or the code itself (see [SiteShow]).
String siteShow(Object? code) => SiteShow.of(code);
