#!/usr/bin/env python3
"""(04-12-2026, the security audit – "complete dependency vulnerability scanning") EVERY PACKAGE OF pubspec.lock asked of the OSV
database (osv.dev – Google's open database of known vulnerabilities; it holds the advisories of pub.dev / GitHub for Dart packages).
Nothing is sent but the packages' names and versions. Prints one line a finding; exit 0 always (the build is not stopped by a new
advisory – it says so with a warning, and the pull request shows it).        python3 tool/deps_audit.py [pubspec.lock]"""
import json, re, sys, urllib.request

lock = open(sys.argv[1] if len(sys.argv) > 1 else 'pubspec.lock', encoding='utf-8').read()
pk = re.findall(r'^  ([a-z0-9_]+):\n(?:    .*\n)*?    source: hosted\n    version: "([^"]+)"', lock, flags=re.M)
git = re.findall(r'^  ([a-z0-9_]+):\n(?:    .*\n)*?    source: git', lock, flags=re.M)
found = 0
for i in range(0, len(pk), 200):
    part = pk[i:i + 200]
    body = json.dumps({'queries': [{'package': {'name': n, 'ecosystem': 'Pub'}, 'version': v} for n, v in part]}).encode()
    try:
        r = json.load(urllib.request.urlopen(urllib.request.Request('https://api.osv.dev/v1/querybatch', body, {'Content-Type': 'application/json'}), timeout=60))
    except Exception as e:  # the database did not answer: said, not guessed
        print('::warning::Dependency scan: osv.dev did not answer (%s) – NOT scanned.' % e); sys.exit(0)
    for (n, v), res in zip(part, r.get('results', [])):
        for vu in res.get('vulns', []) or []:
            found += 1
            print('::warning::Dependency scan: %s %s – %s (https://osv.dev/vulnerability/%s)' % (n, v, vu.get('id'), vu.get('id')))
print('Dependency scan (osv.dev): %d hosted packages asked, %d with a known vulnerability.%s' % (len(pk), found, (' Not in the database (taken from git): ' + ', '.join(git) + '.') if git else ''))
