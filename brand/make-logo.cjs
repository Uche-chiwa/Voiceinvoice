// Writes the VoiceInvoice logo files (SVG) and, with --png, renders PNGs
// through headless Chrome. Run from the project root: node brand/make-logo.cjs --png
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const GREEN = '#1B7F3B';
const INK = '#2A2A2A';
const root = path.resolve(__dirname, '..');

// The mark: a receipt with a torn edge and a sound wave cut out of it, in a
// 100x100 box (the receipt spans x 20–80, y 8–90).
const teeth = [];
for (let x = 80, i = 0; x >= 20; x -= 5, i++) teeth.push(`L${x} ${i % 2 ? 90 : 84}`);
const RECEIPT = `M27 8H73Q80 8 80 15V84${teeth.slice(1).join('')}V15Q20 8 27 8Z`;
const WAVE = [[32, 15], [41, 30], [50, 44], [59, 26], [68, 15]]
  .map(([x, h]) => `<rect x="${x - 3}" y="${45 - h / 2}" width="6" height="${h}" rx="3" fill="#000"/>`).join('');

let ids = 0;
/** The mark's shapes in one colour; the wave is a real cut-out. */
function markShapes(colour) {
  const id = `wave${++ids}`;
  return `<defs><mask id="${id}"><rect width="100" height="100" fill="#fff"/>${WAVE}</mask></defs>` +
    `<path mask="url(#${id})" d="${RECEIPT}" fill="${colour}"/>`;
}
/** Just the mark, cropped close (viewBox around the receipt). */
const markSvg = (colour) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="16 4 68 90">${markShapes(colour)}</svg>`;
/** App icon: white mark on green. rounded = transparent corners;
    otherwise full-bleed (maskable icons, iPhone home screen). */
const iconSvg = (rounded) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">` +
  `<rect width="100" height="100" ${rounded ? 'rx="22"' : ''} fill="${GREEN}"/>` +
  `<g transform="translate(16 16) scale(.68)">${markShapes('#fff')}</g></svg>`;

const files = {
  'brand/voiceinvoice-mark.svg': markSvg(GREEN),
  'brand/voiceinvoice-mark-white.svg': markSvg('#fff'),
  'brand/voiceinvoice-mark-black.svg': markSvg(INK),
  'brand/voiceinvoice-icon.svg': iconSvg(true),
  'brand/voiceinvoice-icon-square.svg': iconSvg(false),
  'showcase/assets/mark.svg': iconSvg(true),
};
for (const [file, svg] of Object.entries(files)) fs.writeFileSync(path.join(root, file), svg + '\n');
console.log('SVG files written');

if (!process.argv.includes('--png')) process.exit(0);

// PNG renders: [output, svg, width, height]
const pngs = [
  ['app/web/icons/Icon-192.png', iconSvg(true), 192, 192],
  ['app/web/icons/Icon-512.png', iconSvg(true), 512, 512],
  ['app/web/icons/Icon-maskable-192.png', iconSvg(false), 192, 192],
  ['app/web/icons/Icon-maskable-512.png', iconSvg(false), 512, 512],
  ['app/web/icons/apple-touch-icon.png', iconSvg(false), 180, 180],
  ['app/web/favicon.png', iconSvg(true), 48, 48],
  ['brand/voiceinvoice-icon-1024.png', iconSvg(true), 1024, 1024],
  ['brand/voiceinvoice-mark-1024.png', markSvg(GREEN), 768, 1016],
];
const chrome = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const tmp = fs.mkdtempSync(path.join(require('os').tmpdir(), 'vi-logo-'));
for (const [out, svg, w, h] of pngs) {
  const page = path.join(tmp, 'page.html');
  fs.writeFileSync(page, `<!DOCTYPE html><html><body style="margin:0;background:transparent">` +
    svg.replace('<svg ', `<svg width="${w}" height="${h}" style="display:block" `) + '</body></html>');
  const dest = path.join(root, out);
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars',
    '--default-background-color=00000000', `--user-data-dir=${path.join(tmp, 'profile')}`,
    `--window-size=${w},${h}`, `--screenshot=${dest}`, 'file:///' + page.split(path.sep).join('/')],
    { stdio: 'ignore' });
  console.log('wrote', out);
}

// The wordmark: "VoiceInvoice" in DM Sans Bold, one colour, tight like the
// app's splash (-0.022em). At 200px the word is 1199px wide.
const font = 'file:///' + path.join(root, 'app/assets/fonts/DMSans-Bold.ttf').split(path.sep).join('/');
const wordmarks = [
  ['brand/voiceinvoice-wordmark.png', INK],
  ['brand/voiceinvoice-wordmark-white.png', '#fff'],
  ['brand/voiceinvoice-wordmark-green.png', GREEN],
];
for (const [out, colour] of wordmarks) {
  const page = path.join(tmp, 'word.html');
  fs.writeFileSync(page, `<!DOCTYPE html><html><head><style>@font-face{font-family:DM;font-weight:700;src:url(${font})}
body{margin:0;background:transparent}div{font:700 200px/240px DM;letter-spacing:-0.022em;color:${colour};white-space:nowrap;padding-left:4px}</style></head>
<body><div>VoiceInvoice</div></body></html>`);
  execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
    '--default-background-color=00000000', `--user-data-dir=${path.join(tmp, 'profile')}`,
    '--virtual-time-budget=3000', '--window-size=1210,240', `--screenshot=${path.join(root, out)}`,
    'file:///' + page.split(path.sep).join('/')], { stdio: 'ignore' });
  console.log('wrote', out);
}

// Link-preview picture (WhatsApp, LinkedIn, X...): 1200x630, brand green,
// white wordmark and the tagline. Linked from web/index.html (og:image).
{
  const page = path.join(tmp, 'share.html');
  const medium = 'file:///' + path.join(root, 'app/assets/fonts/DMSans-Medium.ttf').split(path.sep).join('/');
  fs.writeFileSync(page, `<!DOCTYPE html><html><head><style>
@font-face{font-family:DM;font-weight:700;src:url(${font})}@font-face{font-family:DM;font-weight:500;src:url(${medium})}
body{margin:0;width:1200px;height:630px;background:${GREEN};color:#fff;font-family:DM;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:26px}
.w{font-weight:700;font-size:128px;letter-spacing:-0.022em;line-height:1}.t{font-weight:500;font-size:40px;opacity:.92}
</style></head><body><div class="w">VoiceInvoice</div><div class="t">Say what you sold. It writes the invoice.</div></body></html>`);
  execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
    `--user-data-dir=${path.join(tmp, 'profile')}`, '--virtual-time-budget=3000', '--window-size=1200,630',
    `--screenshot=${path.join(root, 'app/web/og-image.png')}`, 'file:///' + page.split(path.sep).join('/')], { stdio: 'ignore' });
  console.log('wrote app/web/og-image.png');
}
