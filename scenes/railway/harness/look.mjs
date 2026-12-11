// look.mjs — lets the model SEE its own scene and catch errors that only show up when the picture is drawn.
// Part of the harness (written by the reviewer), not part of the scene.
//
// Run from the scene folder:
//   node ../look.mjs                 all standard views
//   node ../look.mjs start lake      only these views
//   node ../look.mjs 10,5,20,0,2,0   a camera of your own: x,y,z then the point it looks at
//   node ../look.mjs --list          print the names of the standard views
// For every view it opens index.html in a real (headless) browser, waits, counts console errors,
// measures frames per second, and saves a picture to _look/<name>.jpg that you can open with the Read tool.
// Exit code 1 when any view has an error.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import puppeteer from 'puppeteer-core';

export const VIEWS = {
  start:     '',                            // the starting camera, what a visitor sees first
  top:       '0,330,2,0,0,0',               // straight down from high above: the outline of track, roads, woods and mountains
  westtown:  '-12,70,-8,-12,0,-10',         // straight down on the west of the town: mill, lake road, parking place
  town:      '30,12,30,5,3,0',              // the town inside the railway loop
  houses:    '-6,5,22,6,2,6',               // houses and the town square, close up
  train:     'train',                       // beside the engine, wherever it is (needs ?view=train in the page)
  coach:     'coach',                       // beside the middle coach (needs ?view=coach in the page)
  car:       'car',                         // beside one moving car, wherever it is (needs ?view=car in the page)
  air:       '60,40,60,0,0,0',              // from the air over the south-east: town, roads and woods together
  lake:      '0,14,-5,0,-1,-32',            // the lake from above
  lakelow:   '0,1.2,-14,0,4,-50',           // low at the south shore looking north: reflections
  fall:      '3,3.5,-22,0,4,-46',           // the waterfall into the lake and the big rock
  river:     '24,16,30,-2,0,8',             // river, wooden bridge and mill, from above the roofs
  southfall: '40,6,135,0,-12,110',          // the fall off the south edge and the cut side of the slab
  mountains: '20,6,120,0,60,-80',           // the three mountains and the sky, from the south
  summits:   '30,9,-20,10,22,-60',          // the summits and the rock above the tunnel, close
  tunnel:    '38,5,-38,16,3,-53',           // the east tunnel mouth
  hill:      '-45,12,40,-78,10,62',         // the castle hill
  castle:    '-62,20,84,-78,15,62',         // the castle walls and towers, close
  road:      '-40,5,48,-20,1,40',           // low beside the main road, looking east to the town
  meadow:    '60,2.2,30,48,1,14',           // eye height on the meadow: grass close up
  edge:      '150,12,70,110,-6,25',         // the east side of the slab from outside
};

const args = process.argv.slice(2);
if (args.includes('--list')) { for (const [k, v] of Object.entries(VIEWS)) console.log(k.padEnd(10), v || '(starting camera)'); process.exit(0); }
let jsonOut = null, seconds = 20;
const names = [];
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--json') jsonOut = args[++i];
  else if (/^t=\d+/.test(args[i])) seconds = +args[i].slice(2);
  else names.push(args[i]);
}
const want = names.length ? names : Object.keys(VIEWS);

const ROOT = process.cwd();
if (!fs.existsSync(path.join(ROOT, 'index.html'))) { console.error('run this from the folder that holds index.html'); process.exit(2); }
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.json': 'application/json' };
const server = http.createServer((req, res) => {
  if (req.url.startsWith('/favicon')) { res.writeHead(204); return res.end(); }
  const p = path.join(ROOT, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (!p.startsWith(ROOT) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
  fs.createReadStream(p).pipe(res);
});
await new Promise(r => server.listen(0, '127.0.0.1', r));
const base = `http://127.0.0.1:${server.address().port}/index.html`;
const outDir = path.join(ROOT, '_look');
fs.mkdirSync(outDir, { recursive: true });
const userDataDir = fs.mkdtempSync('/tmp/valley-look-');
const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  headless: 'new', userDataDir,
  args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist', '--window-size=1024,576', '--disable-background-timer-throttling'],
});
const results = [];
let totalErrors = 0;
try {
  for (const name of want) {
    const view = name in VIEWS ? VIEWS[name] : (/^-?[\d.]+(,-?[\d.]+){5}$/.test(name) ? name : null);
    if (view === null) { console.log(`${name}: unknown view (use --list)`); continue; }
    const label = name in VIEWS ? name : 'custom_' + name.replace(/[^\d]+/g, '_');
    const page = await browser.newPage();
    await page.setViewport({ width: 1024, height: 576 });
    const errs = new Map();
    const note = m => errs.set(m, (errs.get(m) || 0) + 1);
    page.on('console', m => { if (m.type() === 'error') note(m.text().slice(0, 300)); });
    page.on('pageerror', e => note(('Uncaught ' + e.message + ' @ ' + ((e.stack || '').split('\n')[1] || '').trim()).slice(0, 400)));
    page.on('requestfailed', r => note('could not load ' + r.url().slice(0, 120)));
    const url = base + (view ? `?view=${view}&t=${seconds}` : `?t=${seconds}`);
    let fps = 0, loaded = true;
    try {
      await page.goto(url, { waitUntil: 'load', timeout: 40000 });
      await new Promise(r => setTimeout(r, 3500));
      fps = await page.evaluate(() => new Promise(res => { let n = 0; const t0 = performance.now(); const f = () => { n++; if (performance.now() - t0 < 2000) requestAnimationFrame(f); else res(Math.round(n / 2)); }; requestAnimationFrame(f); }));
    } catch (e) { loaded = false; note('page did not load: ' + e.message.slice(0, 200)); }
    const file = path.join(outDir, label + '.jpg');
    try { await page.screenshot({ path: file, type: 'jpeg', quality: 82 }); } catch (e) { note('screenshot failed: ' + e.message.slice(0, 120)); }
    await page.close();
    const nErr = [...errs.values()].reduce((a, b) => a + b, 0);
    totalErrors += nErr;
    results.push({ view: label, errors: nErr, kinds: errs.size, fps, picture: path.relative(ROOT, file), loaded });
    console.log(`${label.padEnd(10)} errors ${String(nErr).padStart(4)} | ${String(fps).padStart(3)} fps | ${path.relative(ROOT, file)}`);
    for (const [m, c] of [...errs].slice(0, 4)) console.log(`           ${c}x ${m}`);
  }
} finally {
  await browser.close(); server.close();
  try { fs.rmSync(userDataDir, { recursive: true, force: true }); } catch {}
}
const minFps = results.length ? Math.min(...results.map(r => r.fps)) : 0;
console.log(totalErrors ? `RESULT: ${totalErrors} errors. The page is broken until this is 0.` : `RESULT: no errors in ${results.length} views, slowest view ${minFps} fps. Now open the pictures and look at them.`);
if (jsonOut) fs.writeFileSync(jsonOut, JSON.stringify({ when: new Date().toISOString(), totalErrors, minFps, views: results }, null, 1));
process.exit(totalErrors ? 1 : 0);
