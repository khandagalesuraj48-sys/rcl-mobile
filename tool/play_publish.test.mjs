// tool/play_publish.mjs against a STAND-IN of Google (a token server and androidpublisher on 127.0.0.1) – nothing reaches Google.
//   node --test tool/play_publish.test.mjs
// A made-up service account (a key made here, thrown away); the token server checks the JWT's signature with its public half.
import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import crypto from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
const ACC = JSON.stringify({ type: 'service_account', client_email: 'stand-in@example.iam.gserviceaccount.com', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }), token_uri: 'http://unused' });

// Google's stand-in: its tracks, what was asked, and switches for the cases
function google() {
  const st = { tracks: { beta: [], production: [] }, edits: {}, log: [], next: 1, vc: 100037, refuse: null, holdReview: false, tokens: 0 };
  const srv = http.createServer((req, res) => {
    const chunks = []; req.on('data', c => chunks.push(c));
    req.on('end', () => {
      const raw = Buffer.concat(chunks), u = new URL(req.url, 'http://x'), p = u.pathname;
      const send = (code, o) => { res.writeHead(code, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(o)); };
      st.log.push(req.method + ' ' + p + u.search);
      if (p === '/token') {
        const f = new URLSearchParams(raw.toString()), a = (f.get('assertion') || '').split('.');
        const ok = f.get('grant_type') === 'urn:ietf:params:oauth:grant-type:jwt-bearer' && a.length === 3 &&
          crypto.createVerify('RSA-SHA256').update(a[0] + '.' + a[1]).verify(publicKey, Buffer.from(a[2], 'base64url'));
        const claims = ok ? JSON.parse(Buffer.from(a[1], 'base64url').toString()) : {};
        if (!ok || claims.scope !== 'https://www.googleapis.com/auth/androidpublisher' || claims.iss !== 'stand-in@example.iam.gserviceaccount.com') return send(400, { error: 'invalid_grant' });
        st.tokens++; return send(200, { access_token: 'tok-' + st.tokens, expires_in: 3600 });
      }
      if (req.headers.authorization !== 'Bearer tok-' + st.tokens) return send(401, { error: { message: 'no token' } });
      const base = '/applications/si.sketchline.lion/edits';
      if (req.method === 'POST' && p === '/v3' + base) { const id = 'e' + st.next++; st.edits[id] = { tracks: JSON.parse(JSON.stringify(st.tracks)) }; return send(200, { id }); }
      let m = p.match(/^\/up\/v3\/applications\/si\.sketchline\.lion\/edits\/(\w+)\/bundles$/);
      if (m) {
        if (u.searchParams.get('uploadType') !== 'media' || req.headers['content-type'] !== 'application/octet-stream') return send(400, { error: { message: 'bad upload' } });
        st.edits[m[1]].bundle = raw.length; return send(200, { versionCode: st.vc });
      }
      m = p.match(/^\/v3\/applications\/si\.sketchline\.lion\/edits\/(\w+)\/tracks\/(\w+)$/);
      if (m && req.method === 'GET') return st.edits[m[1]].tracks[m[2]] ? send(200, { track: m[2], releases: st.edits[m[1]].tracks[m[2]] }) : send(404, { error: { message: 'no track' } });
      if (m && req.method === 'PUT') {
        const b = JSON.parse(raw.toString());
        if (st.refuse === 'notes' && b.releases[0].releaseNotes && b.releases[0].releaseNotes.some(n => n.language !== 'en-US')) return send(400, { error: { message: 'Release notes language mr-IN is not in the listing' } });
        // Google keeps the earlier releases of the track that are not named again (as Play does)
        if (b.releases.some(r => (r.status === 'inProgress' || r.status === 'halted') !== (r.userFraction > 0 && r.userFraction < 1))) return send(400, { error: { message: 'userFraction only with inProgress or halted' } });
        const named = b.releases.flatMap(r => r.versionCodes);
        st.edits[m[1]].tracks[m[2]] = st.edits[m[1]].tracks[m[2]].filter(r => r.status !== 'completed' && !r.versionCodes.some(v => named.includes(v))).concat(b.releases);
        st.edits[m[1]].put = b; return send(200, b);
      }
      m = p.match(/^\/v3\/applications\/si\.sketchline\.lion\/edits\/(\w+):commit$/);
      if (m) {
        if (st.holdReview && u.searchParams.get('changesNotSentForReview') !== 'true') return send(400, { error: { message: 'Changes cannot be sent for review automatically. Please set the query parameter changesNotSentForReview to true.' } });
        st.tracks = st.edits[m[1]].tracks; st.edits[m[1]].committed = true; return send(200, { id: m[1] });
      }
      m = p.match(/^\/v3\/applications\/si\.sketchline\.lion\/edits\/(\w+)$/);
      if (m && req.method === 'DELETE') { st.edits[m[1]].deleted = true; return send(204, {}); }
      send(404, { error: { message: 'not here: ' + p } });
    });
  });
  return new Promise(r => srv.listen(0, '127.0.0.1', () => r({ st, srv, url: 'http://127.0.0.1:' + srv.address().port })));
}

function run(g, args, extra) {
  const env = Object.assign({}, process.env, { PLAY_SERVICE_ACCOUNT_JSON: ACC, PLAY_API: g.url + '/v3', PLAY_UPLOAD_API: g.url + '/up/v3', PLAY_TOKEN_URL: g.url + '/token' }, extra || {});
  return new Promise(resolve => {
    const c = spawn(process.execPath, [path.join(HERE, 'play_publish.mjs')].concat(args), { env, timeout: 30000 });
    let out = ''; c.stdout.on('data', d => { out += d; }); c.stderr.on('data', d => { out += d; });
    c.on('close', code => resolve({ code, out }));
  });
}

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'playpub-'));
const aab = path.join(dir, 'lion-3.233.0-100037.aab'); fs.writeFileSync(aab, crypto.randomBytes(4096));
const notes = path.join(dir, 'notes.txt');
fs.writeFileSync(notes, '# 3.233.0\n<en-US>\n• One card.\n</en-US>\n<mr-IN>\n• एक card.\n</mr-IN>\n');

test('upload: the bundle into beta, 100 %, with its name and notes – committed', async () => {
  const g = await google();
  try {
    const r = await run(g, ['upload', aab, '--track', 'beta', '--notes', notes, '--version', '3.233.0']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /version code 100037 is in "beta"/);
    assert.equal(g.st.tracks.beta.length, 1);
    assert.deepEqual(g.st.tracks.beta[0], { versionCodes: ['100037'], status: 'completed', inAppUpdatePriority: 5, name: '3.233.0 (100037)', releaseNotes: [{ language: 'en-US', text: '• One card.' }, { language: 'mr-IN', text: '• एक card.' }] });
    assert.equal(g.st.tracks.production.length, 0, 'production untouched');
    assert.equal(g.st.edits.e1.bundle, 4096);
  } finally { g.srv.close(); }
});

test('upload: notes of another version are not sent (said) – the bundle still goes', async () => {
  const g = await google();
  try {
    const r = await run(g, ['upload', aab, '--notes', notes, '--version', '3.234.0']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /release notes not sent – the notes file is of 3\.233\.0, not 3\.234\.0/);
    assert.equal(g.st.tracks.beta[0].releaseNotes, undefined);
  } finally { g.srv.close(); }
});

test('upload: a language Play refuses → English only (said)', async () => {
  const g = await google(); g.st.refuse = 'notes';
  try {
    const r = await run(g, ['upload', aab, '--notes', notes, '--version', '3.233.0']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /release notes refused .* English only/);
    assert.deepEqual(g.st.tracks.beta[0].releaseNotes, [{ language: 'en-US', text: '• One card.' }]);
  } finally { g.srv.close(); }
});

test('upload: an app held for review – committed without sending, and he is told to press "Send for review"', async () => {
  const g = await google(); g.st.holdReview = true;
  try {
    const r = await run(g, ['upload', aab, '--notes', notes, '--version', '3.233.0']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /Send for review/);
    assert.ok(g.st.log.some(l => /:commit\?changesNotSentForReview=true/.test(l)));
  } finally { g.srv.close(); }
});

test('upload: no service account → nothing sent, the run is not failed (the bundle stays with the run)', async () => {
  const g = await google();
  try {
    const r = await run(g, ['upload', aab], { PLAY_SERVICE_ACCOUNT_JSON: '' });
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /NOT sent to Google Play/);
    assert.equal(g.st.log.length, 0);
  } finally { g.srv.close(); }
});

test('upload: a wrong key → no token, the run fails, nothing uploaded', async () => {
  const g = await google();
  const other = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey.export({ type: 'pkcs8', format: 'pem' });
  try {
    const r = await run(g, ['upload', aab], { PLAY_SERVICE_ACCOUNT_JSON: JSON.stringify(Object.assign(JSON.parse(ACC), { private_key: other })) });
    assert.equal(r.code, 1, r.out);
    assert.match(r.out, /did not give the service account a token/);
    assert.ok(!g.st.log.some(l => /edits/.test(l)));
  } finally { g.srv.close(); }
});

test('promote: the newest beta higher than production → production, 100 %, its notes and name; the old beta stays', async () => {
  const g = await google();
  g.st.tracks.beta = [{ versionCodes: ['100036'], status: 'completed', name: '3.232.0 (100036)' }, { versionCodes: ['100038'], status: 'completed', name: '3.234.0 (100038)', releaseNotes: [{ language: 'en-US', text: 'x' }] }];
  g.st.tracks.production = [{ versionCodes: ['100035'], status: 'completed' }];
  try {
    const r = await run(g, ['promote']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /version code 100038 promoted from beta to production, 100 % \(production had 100035\)/);
    assert.deepEqual(g.st.tracks.production, [{ versionCodes: ['100038'], status: 'completed', inAppUpdatePriority: 5, name: '3.234.0 (100038)', releaseNotes: [{ language: 'en-US', text: 'x' }] }]);
    assert.equal(g.st.tracks.beta.length, 2, 'beta untouched');
  } finally { g.srv.close(); }
});

test('promote: nothing newer in beta → nothing changed, the edit thrown away', async () => {
  const g = await google();
  g.st.tracks.beta = [{ versionCodes: ['100037'], status: 'completed' }];
  g.st.tracks.production = [{ versionCodes: ['100037'], status: 'completed' }];
  try {
    const r = await run(g, ['promote']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /Nothing new in beta \(beta 100037, production 100037\)/);
    assert.ok(!g.st.log.some(l => /PUT|:commit/.test(l)));
    assert.ok(g.st.edits.e1.deleted);
  } finally { g.srv.close(); }
});

test('promote: a beta that is only a draft or halted is not promoted', async () => {
  const g = await google();
  g.st.tracks.beta = [{ versionCodes: ['100039'], status: 'draft' }, { versionCodes: ['100040'], status: 'halted' }];
  g.st.tracks.production = [{ versionCodes: ['100037'], status: 'completed' }];
  try {
    const r = await run(g, ['promote']);
    assert.equal(r.code, 0, r.out);
    assert.match(r.out, /Nothing new in beta/);
    assert.deepEqual(g.st.tracks.production, [{ versionCodes: ['100037'], status: 'completed' }]);
  } finally { g.srv.close(); }
});

const REL = { versionCodes: ['100062'], status: 'completed', name: '3.260.0 (100062)', releaseNotes: [{ language: 'en-US', text: 'x' }] }, ALL = { versionCodes: ['100061'], status: 'completed', name: '3.259.0 (100061)' };
test('rollout: 10 → 25 → 50 → 100 %, the others keep the version they have; the Sunday promote leaves it alone', async () => {
  const g = await google(); g.st.tracks.beta = [REL]; g.st.tracks.production = [ALL];
  try {
    for (const p of ['10', '25', '50']) {
      const r = await run(g, ['rollout', '--code', '100062', '--percent', p]); assert.equal(r.code, 0, r.out); assert.match(r.out, new RegExp('version code 100062 to ' + p + ' % of the phones'));
      const n = g.st.tracks.production.find(x => x.versionCodes[0] === '100062'), o = g.st.tracks.production.find(x => x.versionCodes[0] === '100061');
      assert.deepEqual([g.st.tracks.production.length, n.status, n.userFraction, n.name, n.inAppUpdatePriority, o.status], [2, 'inProgress', Number(p) / 100, '3.260.0 (100062)', 5, 'completed']);
    }
    const s = await run(g, ['promote']); assert.match(s.out, /Nothing new in beta/); assert.equal(g.st.tracks.production.length, 2);
    const w = await run(g, ['status']); assert.match(w.out, /production: 3\.260\.0 \(100062\) – inProgress 50 %/); assert.match(w.out, /production: 3\.259\.0 \(100061\) – completed/);
    const r = await run(g, ['rollout', '--code', '100062', '--percent', '100']); assert.equal(r.code, 0, r.out);
    assert.deepEqual(g.st.tracks.production.map(x => [x.versionCodes[0], x.status, x.userFraction]), [['100062', 'completed', undefined]]);
    const again = await run(g, ['rollout', '--code', '100062', '--percent', '100']); assert.equal(again.code, 1); assert.match(again.out, /with everybody already/);
  } finally { g.srv.close(); }
});

test('rollout: halted – nobody new gets it, the others keep theirs; it can go on', async () => {
  const g = await google(); g.st.tracks.beta = [REL]; g.st.tracks.production = [ALL];
  try {
    await run(g, ['rollout', '--code', '100062', '--percent', '25']);
    const h = await run(g, ['rollout', '--code', '100062', '--percent', 'halt']); assert.equal(h.code, 0, h.out); assert.match(h.out, /HALTED at 25 %/);
    assert.deepEqual(g.st.tracks.production.map(x => [x.versionCodes[0], x.status]).sort(), [['100061', 'completed'], ['100062', 'halted']]);
    const p = await run(g, ['promote']); assert.match(p.out, /Nothing new in beta/, 'a halted version is never sent to everybody by the Sunday run');
    const on = await run(g, ['rollout', '--code', '100062', '--percent', '50']); assert.equal(on.code, 0, on.out);
    assert.equal(g.st.tracks.production.find(x => x.versionCodes[0] === '100062').userFraction, 0.5);
  } finally { g.srv.close(); }
});

test('rollout: what is not in the beta, an older version, fewer than before, a wrong percent – refused, nothing changed', async () => {
  const g = await google(); g.st.tracks.beta = [REL, { versionCodes: ['100060'], status: 'completed' }]; g.st.tracks.production = [ALL];
  try {
    for (const [a, w] of [[['--code', '100070', '--percent', '10'], /not a completed release of "beta"/], [['--code', '100060', '--percent', '10'], /everybody has 100061, newer/], [['--code', '100062', '--percent', '0'], /percent: 1 to 100/], [['--percent', '10'], /say the version code/], [['--code', '100062', '--percent', 'halt'], /not being rolled out/]]) {
      const r = await run(g, ['rollout'].concat(a)); assert.equal(r.code, 1, r.out); assert.match(r.out, w);
    }
    assert.deepEqual(g.st.tracks.production, [ALL]); assert.ok(!g.st.log.some(l => /:commit/.test(l)));
    await run(g, ['rollout', '--code', '100062', '--percent', '50']); const f = await run(g, ['rollout', '--code', '100062', '--percent', '10']); assert.equal(f.code, 1); assert.match(f.out, /50 % have it already/);
  } finally { g.srv.close(); }
});

test('promote: no service account → the run fails and says where to put it', async () => {
  const g = await google();
  try {
    const r = await run(g, ['promote'], { PLAY_SERVICE_ACCOUNT_JSON: '' });
    assert.equal(r.code, 1, r.out);
    assert.match(r.out, /PLAY_SERVICE_ACCOUNT_JSON is not set/);
  } finally { g.srv.close(); }
});

test('the release notes file of the repository is of the version in pubspec.yaml and fits Play (500 letters a language)', async () => {
  const { notesOf } = await import('./play_publish.mjs');
  const ver = fs.readFileSync(path.join(HERE, '..', 'pubspec.yaml'), 'utf8').match(/^version:\s*([^+\s]+)/m)[1];
  const n = notesOf(fs.readFileSync(path.join(HERE, '..', 'play', 'release-notes.txt'), 'utf8'), ver);
  assert.equal(n.why, '', 'play/release-notes.txt: ' + n.why);
  assert.ok(n.notes.some(x => x.language === 'en-US'));
});

test.after(() => { fs.rmSync(dir, { recursive: true, force: true }); });
