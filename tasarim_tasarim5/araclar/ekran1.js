(await figma.getNodeByIdAsync('261:194'))?.remove();
const f = screen('01 · Açılış', 900, grad([[0, '#5A68DA'], [0.38, '#7C93F1'], [0.75, '#9FB4F8'], [1, '#B5C6FB']]));
// arka plan şekilleri
V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="80" height="120" viewBox="0 0 80 120"><circle cx="10" cy="56" r="52" fill="#7389F0"/></svg>`, -10, 64, 'Top · sol');
V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="60" height="100" viewBox="0 0 60 100"><circle cx="54" cy="48" r="46" fill="#C2E86B"/></svg>`, 340, 192, 'Top · sağ');
V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="390" height="610" viewBox="0 0 390 610">
<path d="M0 0 C40 2 78 22 92 56 C112 50 132 70 126 100 C118 128 88 132 74 124 C96 150 104 184 92 214 C112 214 130 236 124 262 C116 290 92 296 76 290 L74 610 L0 610 Z" fill="#FBF4E2"/>
<path d="M390 210 C362 206 338 224 334 252 C318 254 300 272 302 296 C304 316 318 330 336 334 L340 610 L390 610 Z" fill="#FBF4E2"/>
</svg>`, 0, 236, 'Bulutlar');
const leafL = V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="110" height="200" viewBox="0 0 110 200"><path d="M-6 20 C40 10 96 44 98 100 C60 104 22 84 -6 60 Z" fill="#3F8D35"/><path d="M-6 96 C34 90 84 116 90 168 C54 170 18 152 -6 134 Z" fill="#2E7430"/><path d="M-4 30 C30 44 62 64 90 96" stroke="#5FA84B" stroke-width="2" fill="none"/></svg>`, -14, 410, 'Yaprak · sol');
leafL.effects = blur(3.5);
V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="70" height="170" viewBox="0 0 70 170"><path d="M70 4 C28 22 6 74 18 140 C40 128 60 104 70 74 Z" fill="#3D8C37"/><path d="M68 16 C46 50 30 90 22 132" stroke="#6CB552" stroke-width="2" fill="none" stroke-linecap="round"/></svg>`, 322, 446, 'Yaprak · sağ');
status(f, '#FFFFFF');
T(f, 'Bitkilerine', { x: 0, y: 104, size: 58, fam: 'Grandstander', style: 'Black', color: '#FFFFFF', w: 390, align: 'CENTER', lh: 62, name: 'Başlık 1' });
T(f, 'merhaba!', { x: 0, y: 160, size: 58, fam: 'Grandstander', style: 'Black', color: '#C8EF5C', w: 390, align: 'CENTER', lh: 62, name: 'Başlık 2' });
T(f, 'Daha sağlıklı bitkiler,\ndaha mutlu yaşam alanları 🌱', { x: 0, y: 238, size: 16.5, style: 'Medium', color: '#FFFFFF', w: 390, align: 'CENTER', lh: 25, name: 'Alt başlık' });
V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="56" height="62" viewBox="0 0 56 62"><path d="M24 4 L33 30" stroke="#FFF0B3" stroke-width="7" stroke-linecap="round"/><path d="M4 22 L22 36" stroke="#FFF0B3" stroke-width="7" stroke-linecap="round"/></svg>`, 116, 318, 'Işık');
leafy(f, 'Poz=Kafa, İfade=Mutlu', 380, 10, 314);
V(f, `<svg xmlns="http://www.w3.org/2000/svg" width="390" height="240" viewBox="0 0 390 240"><path d="M0 8 C70 -2 140 2 196 14 C262 28 330 22 390 6 L390 240 L0 240 Z" fill="#FBF4E2"/></svg>`, 0, 618, 'Zemin');
const bub = bubble(f, { x: 210, y: 314, w: 173, h: 110, tail: 'bl', tx: 22 });
T(bub, 'Ben Leafy!', { x: 18, y: 15, size: 15.5, style: 'Bold', color: '#15203A' });
T(bub, 'Sana bitkilerinin bakımında yardımcı olacağım! 💚', { x: 18, y: 38, size: 13.5, color: '#2A3150', w: 146, lh: 19, name: 'Balon metni' });
const b1 = B(f, { x: 34, y: 660, w: 322, h: 56, r: 28, fill: '#16203A', name: 'Düğme · Hemen Kayıt Ol' });
T(b1, 'Hemen Kayıt Ol', { x: 0, y: 17, size: 17, style: 'Semi Bold', color: '#FFFFFF', w: 322, align: 'CENTER' });
V(b1, ARROW('#FFFFFF'), 238, 17, 'Ok');
const b2 = B(f, { x: 34, y: 727, w: 322, h: 56, r: 28, fill: null, name: 'Düğme · Giriş Yap' });
b2.strokes = solid('#5B8C4A'); b2.strokeWeight = 1.5;
T(b2, 'Giriş Yap', { x: 0, y: 17, size: 17, style: 'Semi Bold', color: '#15203A', w: 322, align: 'CENTER' });
T(f, 'Bitkilerinle birlikte daha yeşil bir dünya 🌍', { x: 0, y: 801, size: 12.5, color: '#6B7088', w: 390, align: 'CENTER', name: 'Alt not' });
await f.screenshot({ scale: 1 });
return f.id;
