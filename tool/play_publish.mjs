#!/usr/bin/env node
// PLAY – the bundle into Google Play's BETA (Open testing) by itself, and every Sunday the newest beta to everybody (17-12-2026 – his words:
// "ethun pudhe app warti je kahi updet jatil sagle beta madhun jatil play store la je beta madhe aahet tyanach beta milel joining from play
// store asel ok join zal ki lagech beta updets miltil … every sunday auto all beta automatic stable version sathi push hoil sunday morning 6
// am"; his answers: Open testing – anyone joins from the Play Store page; a bundle goes to beta when he says "AAB de"; Sunday: to everybody,
// 100 %).
//   node tool/play_publish.mjs upload <file.aab> [--track beta] [--notes play/release-notes.txt] [--version 3.233.0]
//   node tool/play_publish.mjs promote [--from beta] [--to production]
// Google Play Developer API v3 (androidpublisher), with the service account of the GitHub secret PLAY_SERVICE_ACCOUNT_JSON (never in a file,
// never printed). No package of npm – Node's own fetch and crypto. PLAY_API / PLAY_UPLOAD_API / PLAY_TOKEN_URL point the tests at a stand-in.
//   upload:  a new edit → the bundle → the track's release (status "completed": Google reviews it, then it is live for the testers) → commit.
//   promote: the newest COMPLETED release of beta whose version is higher than every release of production → production, 100 %, with its
//            notes; nothing newer → nothing done (said). Never a release taken away; Google reviews a production release as always.
// Release notes (Play's <en-US> … </en-US> blocks, 500 letters each) come from play/release-notes.txt – only when its first line names the
// version of the bundle ("# 3.233.0"); else the release goes without notes and it is said.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { pathToFileURL } from 'node:url';

const PKG = process.env.PLAY_PACKAGE || 'si.sketchline.lion';
const API = (process.env.PLAY_API || 'https://androidpublisher.googleapis.com/androidpublisher/v3').replace(/\/$/, '');
const UP = (process.env.PLAY_UPLOAD_API || 'https://androidpublisher.googleapis.com/upload/androidpublisher/v3').replace(/\/$/, '');
// (3.251.0) Google's in-app update priority, 0–5: 5 = the highest (asked 25-12-2026)
const PRIORITY = 5;
const say = m => console.log(m);
const fail = m => { console.log('::error::' + m); process.exit(1); };

export function account(raw) {
  let j; try { j = JSON.parse(raw || ''); } catch (e) { return null; }
  return j && j.client_email && j.private_key ? j : null;
}

// the service account's token (a JWT signed with its own key – RS256)
export async function token(acc) {
  const b64 = o => Buffer.from(typeof o === 'string' ? o : JSON.stringify(o)).toString('base64url');
  const now = Math.floor(Date.now() / 1000), aud = process.env.PLAY_TOKEN_URL || acc.token_uri || 'https://oauth2.googleapis.com/token';
  const body = b64({ alg: 'RS256', typ: 'JWT' }) + '.' + b64({ iss: acc.client_email, scope: 'https://www.googleapis.com/auth/androidpublisher', aud: aud, iat: now, exp: now + 3600 });
  const sig = crypto.createSign('RSA-SHA256').update(body).sign(acc.private_key).toString('base64url');
  const r = await fetch(aud, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: 'grant_type=' + encodeURIComponent('urn:ietf:params:oauth:grant-type:jwt-bearer') + '&assertion=' + body + '.' + sig, signal: AbortSignal.timeout(60000) });
  const t = await r.json().catch(() => ({}));
  if (!r.ok || !t.access_token) throw new Error('Google did not give the service account a token (' + r.status + ' ' + (t.error_description || t.error || '') + ') – is the JSON of PLAY_SERVICE_ACCOUNT_JSON whole?');
  return t.access_token;
}

function client(tok) {
  return async function call(method, url, body, type) {
    const h = { Authorization: 'Bearer ' + tok };
    if (body !== undefined) h['Content-Type'] = type || 'application/json';
    const r = await fetch(url, { method: method, headers: h, body: body === undefined ? undefined : type ? body : JSON.stringify(body), signal: AbortSignal.timeout(type ? 1800000 : 120000) });
    const txt = await r.text(); let j = {}; try { j = txt ? JSON.parse(txt) : {}; } catch (e) { j = { raw: txt }; }
    if (!r.ok) { const m = (j.error && j.error.message) || j.raw || r.statusText; const e = new Error(method + ' ' + url.replace(/^https?:\/\/[^/]+/, '') + ' → ' + r.status + ': ' + m); e.status = r.status; throw e; }
    return j;
  };
}

// Play's notes: <en-US> … </en-US> blocks; only the ones of THIS version (the file's first line "# 3.233.0")
export function notesOf(text, version) {
  if (!text) return { notes: [], why: 'no notes file' };
  const first = (text.split('\n')[0] || '').replace(/^#\s*/, '').trim();
  if (version && first !== version) return { notes: [], why: 'the notes file is of ' + (first || 'no version') + ', not ' + version };
  const notes = []; const re = /<([a-z]{2,3}(?:-[A-Z]{2})?)>\n?([\s\S]*?)\n?<\/\1>/g; let m;
  while ((m = re.exec(text))) { const t = m[2].trim(); if (t.length > 500) return { notes: [], why: m[1] + ' is ' + t.length + ' letters – Play takes 500' }; if (t) notes.push({ language: m[1], text: t }); }
  return { notes: notes, why: notes.length ? '' : 'no <language> block in the notes file' };
}

const top = rels => Math.max(0, ...rels.flatMap(r => (r.versionCodes || []).map(Number)));

// commit; an app Google holds for review asks for "changesNotSentForReview" – then the change is kept and HE presses "Send for review"
async function commit(call, id) {
  try { await call('POST', API + '/applications/' + PKG + '/edits/' + id + ':commit', {}); return ''; }
  catch (e) {
    if (!/changesNotSentForReview/.test(e.message)) throw e;
    await call('POST', API + '/applications/' + PKG + '/edits/' + id + ':commit?changesNotSentForReview=true', {});
    return 'Google Play did not send it for review by itself – Play Console → Publishing overview → "Send for review".';
  }
}

// the track's release; notes in a language Play refuses → again with English only, then without notes (said)
async function putTrack(call, id, track, rel, warn) {
  const tries = [rel];
  if (rel.releaseNotes && rel.releaseNotes.length) {
    const en = rel.releaseNotes.filter(n => n.language === 'en-US');
    if (en.length && en.length < rel.releaseNotes.length) tries.push(Object.assign({}, rel, { releaseNotes: en }));
    const bare = Object.assign({}, rel); delete bare.releaseNotes; tries.push(bare);
  }
  for (let i = 0; i < tries.length; i++) {
    try { await call('PUT', API + '/applications/' + PKG + '/edits/' + id + '/tracks/' + track, { track: track, releases: [tries[i]] }); return tries[i]; }
    catch (e) {
      if (i === tries.length - 1 || e.status !== 400 || !/release ?notes|language|locale/i.test(e.message)) throw e;
      warn('release notes refused (' + e.message + ') – ' + (tries[i + 1].releaseNotes ? 'English only' : 'no notes'));
    }
  }
}

export async function upload(call, file, track, notes, name, warn) {
  warn = warn || (() => {});
  const edit = await call('POST', API + '/applications/' + PKG + '/edits', {});
  try {
    const b = await call('POST', UP + '/applications/' + PKG + '/edits/' + edit.id + '/bundles?uploadType=media', fs.readFileSync(file), 'application/octet-stream');
    const vc = String(b.versionCode);
    say('uploaded: version code ' + vc);
    const rel = { versionCodes: [vc], status: 'completed', inAppUpdatePriority: PRIORITY }; if (name) rel.name = name; if (notes.length) rel.releaseNotes = notes;
    const put = await putTrack(call, edit.id, track, rel, warn);
    const held = await commit(call, edit.id); if (held) warn(held);
    return { versionCode: vc, track: track, notes: (put.releaseNotes || []).map(x => x.language) };
  } catch (e) { await call('DELETE', API + '/applications/' + PKG + '/edits/' + edit.id).catch(() => {}); throw e; }
}

export async function promote(call, from, to, warn, only) {
  warn = warn || (() => {});
  const edit = await call('POST', API + '/applications/' + PKG + '/edits', {});
  try {
    const a = await call('GET', API + '/applications/' + PKG + '/edits/' + edit.id + '/tracks/' + from);
    const b = await call('GET', API + '/applications/' + PKG + '/edits/' + edit.id + '/tracks/' + to).catch(e => { if (e.status === 404) return { releases: [] }; throw e; });
    const done = (a.releases || []).filter(r => r.status === 'completed');
    const newest = done.sort((x, y) => top([y]) - top([x]))[0], live = top((b.releases || []).filter(r => r.status !== 'draft'));
    if (!newest || top([newest]) <= live) { await call('DELETE', API + '/applications/' + PKG + '/edits/' + edit.id).catch(() => {}); return { nothing: true, beta: newest ? top([newest]) : 0, live: live }; }
    if (only && String(top([newest])) !== String(only)) throw new Error('the newest beta is version code ' + top([newest]) + ', not ' + only + ' – nothing promoted');
    const rel = { versionCodes: newest.versionCodes, status: 'completed', inAppUpdatePriority: PRIORITY };
    if (newest.name) rel.name = newest.name; if (newest.releaseNotes && newest.releaseNotes.length) rel.releaseNotes = newest.releaseNotes;
    await putTrack(call, edit.id, to, rel, warn);
    const held = await commit(call, edit.id); if (held) warn(held);
    return { promoted: top([newest]), live: live };
  } catch (e) { await call('DELETE', API + '/applications/' + PKG + '/edits/' + edit.id).catch(() => {}); throw e; }
}

const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > -1 ? process.argv[i + 1] : d; };
async function main() {
  const cmd = process.argv[2];
  if (cmd !== 'upload' && cmd !== 'promote') fail('use: upload <file.aab> | promote');
  const acc = account(process.env.PLAY_SERVICE_ACCOUNT_JSON);
  if (!acc) {
    if (cmd === 'upload') { say('::warning::PLAY_SERVICE_ACCOUNT_JSON is not set – the bundle is NOT sent to Google Play; it stays with the run (play-bundle) to upload by hand.'); return; }
    fail('PLAY_SERVICE_ACCOUNT_JSON is not set – nothing can be promoted (GitHub → this repository → Settings → Secrets and variables → Actions).');
  }
  const call = client(await token(acc));
  if (cmd === 'upload') {
    const file = process.argv[3]; if (!file || !fs.existsSync(file)) fail('no bundle file: ' + file);
    const nf = arg('notes', 'play/release-notes.txt'), n = notesOf(fs.existsSync(nf) ? fs.readFileSync(nf, 'utf8') : '', arg('version', ''));
    if (n.why) say('::warning::release notes not sent – ' + n.why);
    const v = arg('version', ''), warn = m => say('::warning::' + m);
    const r = await upload(call, file, arg('track', 'beta'), n.notes, v ? v + ' (' + path.basename(file).replace(/^.*-(\d+)\.aab$/, '$1') + ')' : '', warn);
    say('::notice::Google Play: version code ' + r.versionCode + ' is in "' + r.track + '" – Google reviews it, then the testers get it' + (r.notes.length ? ' (notes: ' + r.notes.join(', ') + ')' : ''));
  } else {
    const r = await promote(call, arg('from', 'beta'), arg('to', 'production'), m => say('::warning::' + m), arg('only', ''));
    if (r.nothing) say('::notice::Nothing new in beta (beta ' + r.beta + ', production ' + r.live + ') – nothing promoted.');
    else say('::notice::Google Play: version code ' + r.promoted + ' promoted from beta to production, 100 % (production had ' + r.live + ') – Google reviews it, then everybody gets it.');
  }
}
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main().catch(e => fail(e.message));
