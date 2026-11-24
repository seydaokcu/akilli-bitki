// SVG dosyalarını saydam arka planlı PNG'ye çevirir (sistemdeki Chrome ile).
// Kullanım: node svg2png.mjs <cikti-klasoru> <olcek> a.svg b.svg ...
import { readFileSync, mkdirSync } from 'node:fs';
import { basename, join, resolve } from 'node:path';
import { createRequire } from 'node:module';

const require = createRequire('C:/Users/user/.claude/skills/tasarim-studyosu/scripts/package.json');
const puppeteer = require('puppeteer-core');

const [out, scaleArg, ...files] = process.argv.slice(2);
const scale = Number(scaleArg || 4);
mkdirSync(out, { recursive: true });
const browser = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: 'new' });
const page = await browser.newPage();
for (const f of files) {
  const svg = readFileSync(f, 'utf8');
  const m = svg.match(/viewBox="([\d.\s-]+)"/);
  const [, , w, h] = m[1].trim().split(/\s+/).map(Number);
  await page.setViewport({ width: Math.ceil(w), height: Math.ceil(h), deviceScaleFactor: scale });
  await page.setContent(`<html><body style="margin:0;background:transparent">${svg.replace('<svg ', `<svg width="${w}" height="${h}" `)}</body></html>`);
  const el = await page.$('svg');
  const dst = join(resolve(out), basename(f, '.svg') + '.png');
  await el.screenshot({ path: dst, omitBackground: true });
  console.log(dst, Math.round(w * scale) + 'x' + Math.round(h * scale));
}
await browser.close();
