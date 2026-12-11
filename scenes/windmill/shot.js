// 20-direction sweep harness: orbits around the island at several altitudes,
// one screenshot per direction, logs any page errors.
// usage: node shot.js <round>
const puppeteer = require("~/code-bear-channel/jepa-video/node_modules/puppeteer-core");
const path = require("path");

const ROUND = process.argv[2] || "0";
const URL = "file://" + path.join(__dirname, "index.html");

// 20 azimuths (every 18°) x 3 altitude tiers = 60 would be too many;
// take a full 20-direction ring at mid altitude, then 6 extras at other altitudes.
const VIEWS = [];
for (let k = 0; k < 20; k++) {
  const th = (k / 20) * Math.PI * 2;
  VIEWS.push([`dir${String(k).padStart(2, "0")}`, 58, th, 1.35]);
}
VIEWS.push(["hi_front",  70,  0.71, 0.80]);   // from above
VIEWS.push(["lo_front",  52,  0.71, 1.88]);   // from below
VIEWS.push(["far",      135,  0.90, 1.30]);   // far out
VIEWS.push(["close",     24,  0.10, 1.45]);   // tight on the village
VIEWS.push(["belowwf",   46,  2.62, 1.86]);   // under the waterfall
VIEWS.push(["topdown",   90,  0.00, 0.35]);   // near top-down
VIEWS.push(["highmill",  18, -0.60, 0.85]);   // user's high angle over the windmill

(async () => {
  const browser = await puppeteer.launch({
    executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    headless: "new",
    args: ["--no-sandbox", "--enable-unsafe-swiftshader", "--disable-gpu", "--user-data-dir=~/windmill-sky-island/.profile",
           "--hide-scrollbars", "--window-size=1280,800"],
    defaultViewport: { width: 1280, height: 800 },
  });
  const page = await browser.newPage();
  const errors = [];
  page.on("console", m => {
    const t = m.text();
    if (/deprecated|ReadPixels|CVDisplayLink/.test(t)) return;
    if (m.type() === "error" || /uncaught|referenceerror|typeerror/i.test(t)) errors.push(t);
  });
  page.on("pageerror", e => errors.push("PAGEERROR: " + e.message));
  await page.goto(URL, { waitUntil: "load", timeout: 90000 });
  await new Promise(r => setTimeout(r, 5000));
  console.log("scene hook:", await page.evaluate(() => !!window.__ctl));
  for (const [name, r, th, ph] of VIEWS) {
    await page.evaluate((r, th, ph) => window.__ctl.setView(r, th, ph), r, th, ph);
    await new Promise(res => setTimeout(res, 550));
    await page.screenshot({ path: `shots/r${ROUND}_${name}.png` });
  }
  console.log("shots:", VIEWS.length);
  const uniq = [...new Set(errors)];
  console.log("ERRORS:", uniq.length ? uniq.slice(0, 5).join(" | ") : "none");
  await browser.close();
})().catch(e => { console.error("HARNESS FAIL", e); process.exit(1); });