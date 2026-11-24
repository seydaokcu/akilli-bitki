// Tasarım5 ekranları için ortak yardımcılar (use_figma kodunun başına eklenir).
const page = await figma.getNodeByIdAsync('246:204');
await figma.setCurrentPageAsync(page);
await Promise.all([
  ...['Regular', 'Medium', 'Semi Bold', 'Bold', 'Extra Bold'].map(s => figma.loadFontAsync({ family: 'Inter', style: s })),
  figma.loadFontAsync({ family: 'Grandstander', style: 'Black' }),
  figma.loadFontAsync({ family: 'Noto Color Emoji', style: 'Regular' }),
]);
const hex = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const solid = (h, o = 1) => [{ type: 'SOLID', color: hex(h), opacity: o }];
const grad = (stops, t = [[0, 1, 0], [-1, 0, 1]]) => [{ type: 'GRADIENT_LINEAR', gradientTransform: t, gradientStops: stops.map(([p, h, a = 1]) => ({ position: p, color: { ...hex(h), a } })) }];
const shadow = (a = 0.08, y = 6, r = 18, c = '#3F3319') => [{ type: 'DROP_SHADOW', color: { ...hex(c), a }, offset: { x: 0, y }, radius: r, spread: 0, visible: true, blendMode: 'NORMAL' }];
const blur = r => [{ type: 'LAYER_BLUR', radius: r, visible: true }];
// Metin; emoji karakterleri otomatik Noto Color Emoji ile.
function T(parent, s, { x = 0, y = 0, size = 16, style = 'Regular', fam = 'Inter', color = '#15203A', w = null, align = 'LEFT', lh = null, ls = 0, name = null, bold = [] } = {}) {
  const t = figma.createText();
  t.fontName = { family: fam, style }; t.characters = s; t.fontSize = size; t.fills = solid(color); t.textAlignHorizontal = align;
  if (lh) t.lineHeight = { unit: 'PIXELS', value: lh };
  if (ls) t.letterSpacing = { unit: 'PERCENT', value: ls };
  for (const b of bold) { const i = s.indexOf(b); if (i >= 0) t.setRangeFontName(i, i + b.length, { family: fam, style: 'Bold' }); }
  const re = /\p{Extended_Pictographic}️?/gu; let m;
  while ((m = re.exec(s))) t.setRangeFontName(m.index, m.index + m[0].length, { family: 'Noto Color Emoji', style: 'Regular' });
  if (w) { t.resize(w, t.height); t.textAutoResize = 'HEIGHT'; }
  t.x = x; t.y = y; t.name = name || s.slice(0, 30); parent.appendChild(t); return t;
}
function V(parent, svg, x, y, name) { const n = figma.createNodeFromSvg(svg); n.x = x; n.y = y; n.name = name; parent.appendChild(n); return n; }
function B(parent, { x, y, w, h, r = 0, fill = '#FFFFFF', o = 1, name = 'Kutu', clip = true, eff = null, fills = null }) {
  const b = figma.createFrame(); b.resize(w, h); b.x = x; b.y = y; b.cornerRadius = r;
  b.fills = fills || (fill ? solid(fill, o) : []); b.name = name; b.clipsContent = clip; if (eff) b.effects = eff; parent.appendChild(b); return b;
}
function screen(name, x, fills) {
  const f = figma.createFrame(); f.name = name; f.resize(390, 844); f.x = x; f.y = 1000; f.cornerRadius = 36; f.clipsContent = true; f.fills = fills; page.appendChild(f); return f;
}
function status(f, c) {
  T(f, '9:41', { x: 30, y: 14, size: 15, style: 'Semi Bold', color: c, name: 'Saat' });
  V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="70" height="14" viewBox="0 0 70 14"><rect x="0" y="9" width="3" height="5" rx="1" fill="${c}"/><rect x="5" y="6" width="3" height="8" rx="1" fill="${c}"/><rect x="10" y="3" width="3" height="11" rx="1" fill="${c}"/><rect x="15" y="0" width="3" height="14" rx="1" fill="${c}"/><path d="M28 5 A10 10 0 0 1 42 5 L40 7 A7 7 0 0 0 30 7 Z M31 8 A5.5 5.5 0 0 1 39 8 L35 12 Z" fill="${c}"/><rect x="47" y="1.5" width="20" height="11" rx="3" fill="none" stroke="${c}" stroke-width="1.4"/><rect x="49" y="3.5" width="15" height="7" rx="1.5" fill="${c}"/></svg>`, 296, 18, 'Durum çubuğu');
}
const mset = await figma.getNodeByIdAsync('259:459');
const fset = await figma.getNodeByIdAsync('260:290');
function leafy(parent, variant, width, x, y, name = 'Leafy') {
  const c = mset.children.find(c => c.name === variant); const i = c.createInstance(); i.rescale(width / c.width); i.x = x; i.y = y; i.name = name; parent.appendChild(i); return i;
}
function face(parent, kind, size, x, y, name) {
  const c = fset.children.find(c => c.name === 'Gün=' + kind); const i = c.createInstance(); i.rescale(size / 120); i.x = x; i.y = y; i.name = name; parent.appendChild(i); return i;
}
// Konuşma balonu: kuyruk yönü 'bl' (alt-sol, aşağı), 'br' (alt-sağ), 'l' (sol)
function bubble(parent, { x, y, w, h, tail = 'bl', tx = 24, fill = '#FFFBEF', name = 'Konuşma balonu' }) {
  const b = B(parent, { x, y, w, h, r: 22, fill, name, clip: false, eff: shadow(0.10, 6, 16, '#1C2340') });
  if (tail === 'bl') V(b, `<svg xmlns="http://www.w3.org/2000/svg" width="22" height="20" viewBox="0 0 22 20"><path d="M0 0 H22 L4 20 Z" fill="${fill}"/></svg>`, tx, h - 1, 'Kuyruk');
  if (tail === 'br') V(b, `<svg xmlns="http://www.w3.org/2000/svg" width="22" height="20" viewBox="0 0 22 20"><path d="M0 0 H22 L18 20 Z" fill="${fill}"/></svg>`, tx, h - 1, 'Kuyruk');
  if (tail === 'l') V(b, `<svg xmlns="http://www.w3.org/2000/svg" width="18" height="22" viewBox="0 0 18 22"><path d="M18 0 V22 L0 20 Z" fill="${fill}"/></svg>`, -17, tx, 'Kuyruk');
  return b;
}
const ARROW = c => `<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 22 22"><path d="M4 11 H18 M12 5 L18 11 L12 17" fill="none" stroke="${c}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
