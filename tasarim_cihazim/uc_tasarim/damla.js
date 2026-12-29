// Damla maskotu (Damla simülasyonundan): damla(seviye, asama, gezinmeAlani)
const S=[
 {ad:'Dopdolu',rng:'%80 ve üstü',ornek:92,renk:'#5E9B2A',zemin:'#E3EED0',yazi:'#2F5A16',eyes:'happy',mouth:'laugh',fx:'splash',tip:1,metin:'Depo dopdolu, Damla’nın keyfi yerinde. Sulama normal çalışıyor.'},
 {ad:'Rahat',rng:'%50 – %79',ornek:65,renk:'#7FA43A',zemin:'#E8EFD0',yazi:'#3B5E1E',eyes:'dot',mouth:'smile',fx:'spark',tip:1,metin:'Her şey yolunda, su yeterli. Bir süre su eklemen gerekmez.'},
 {ad:'Hatırlatma',rng:'%35 – %49',ornek:42,renk:'#C9A23A',zemin:'#F6EDCB',yazi:'#6E5410',eyes:'dot',mouth:'line',fx:'drop',tip:1,metin:'Depo yarıya indi. Birkaç gün içinde doldurman iyi olur.'},
 {ad:'Uyarı',rng:'%20 – %34',ornek:27,renk:'#E2A33A',zemin:'#FBEBCB',yazi:'#7A4C05',eyes:'worry',mouth:'o',fx:'sweat',tip:1,metin:'Depo azalıyor. Bugün doldurman iyi olur.'},
 {ad:'Kızgın',rng:'%10 – %19',ornek:15,renk:'#D9773F',zemin:'#F9E0D0',yazi:'#8A3A10',eyes:'angry',mouth:'frown',fx:'mark',tip:0,metin:'Depo kritik seviyede. Bitkiler susuz kalmasın diye hemen su ekle.'},
 {ad:'Öfke',rng:'%1 – %9',ornek:5,renk:'#C9513A',zemin:'#F7DBD3',yazi:'#862A17',eyes:'angry2',mouth:'shout',fx:'steam',tip:0,metin:'Son uyarı: depo bitmek üzere. Hemen su ekle.'},
 {ad:'Boş',rng:'%0',ornek:0,renk:'#A35A4A',zemin:'#EFDDD7',yazi:'#6E2E22',eyes:'sleep',mouth:'tiny',fx:'puddle',tip:0,metin:'Depo bomboş. Su eklenene kadar pompa çalışamaz.'},
 {ad:'Ölçüm yok',rng:'–',ornek:null,renk:'#8C907E',zemin:'#ECEAE2',yazi:'#4A4E40',eyes:'dot',mouth:'flat',fx:'ask',tip:0,metin:'Depo sensörü ölçüm yapamıyor. Kartın bağlantısını kontrol et.'}
];
// zıplama: [yükseklik px, süre sn] — keyifliyken yüksek ve neşeli, sinirliyken hızlı tepinme, boşken yorgun
const HOP=[[52,.85],[34,1.05],[18,1.35],[12,.62],[9,.5],[13,.4],[4,2.4],[5,2]];
const asama=v=>v==null?7:v>=80?0:v>=50?1:v>=35?2:v>=20?3:v>=10?4:v>=1?5:6;
let uid=0;
function damla(v,a,r=0){
  const s=S[a],id='d'+(uid++),lv=v==null?55:v;
  const H=138, w=80;
  const L=120-w,R=120+w,B=200,T=B-H;
  const k=.56;
  let d=`M${L},${B-6} C${L},${T+H*.3} ${120-w*k},${T} ${120},${T}`;
  if(true) d=`M${L},${B-6} C${L},${T+H*.32} ${120-w*k},${T+2} 107,${T+4} Q114,${T} 116,${T-14} Q120,${T-24} 124,${T-14} Q126,${T} 133,${T+4} C${120+w*k},${T+2} ${R},${T+H*.32} ${R},${B-6}`;
  else d+=` C${120+w*k},${T} ${R},${T+H*.3} ${R},${B-6}`;
  const seg=(2*w+20)/6;let x=R+10;
  d+=` Q${R+14},${B} ${x},${B+3}`;
  for(let i=0;i<6;i++){const nx=x-seg;d+=` Q${x-seg/2},${B+(i%2?5:9)} ${nx},${B+3}`;x=nx}
  d+=` Q${L-14},${B} ${L},${B-6} Z`;
  const grey=a===7,fill1=grey?'#E3E8EC':'#CFE7FA',fill2=grey?'#C9D1D8':'#A9D2F2',band=grey?'#B7C1CA':'#8EC1EC';
  const ey=T+H*.5, sp=30;
  const eye=(cx)=>{switch(s.eyes){
    case 'happy':return `<path d="M${cx-8},${ey+2} Q${cx},${ey-8} ${cx+8},${ey+2}" fill="none" stroke="#1E2440" stroke-width="3.4" stroke-linecap="round"/>`;
    case 'sleep':return `<path d="M${cx-8},${ey-1} Q${cx},${ey+6} ${cx+8},${ey-1}" fill="none" stroke="#1E2440" stroke-width="3" stroke-linecap="round"/>`;
    default:return `<ellipse cx="${cx}" cy="${ey}" rx="5.4" ry="7.6" fill="#1E2440"/><circle cx="${cx+1.6}" cy="${ey-3}" r="2" fill="#fff"/>`}};
  let brows='';
  if(s.eyes==='worry')brows=`<path d="M${120-sp-7},${ey-14} L${120-sp+7},${ey-17} M${120+sp-7},${ey-17} L${120+sp+7},${ey-14}" stroke="#1E2440" stroke-width="2.6" stroke-linecap="round"/>`;
  if(s.eyes==='angry'||s.eyes==='angry2'){const t=s.eyes==='angry2'?8:5;brows=`<path d="M${120-sp-9},${ey-15-t} L${120-sp+8},${ey-10} M${120+sp+9},${ey-15-t} L${120+sp-8},${ey-10}" stroke="#1E2440" stroke-width="3.2" stroke-linecap="round"/>`}
  const my=ey+15;let m='';
  switch(s.mouth){
    case 'laugh':m=`<path d="M107,${my-2} Q120,${my-4} 133,${my-2} Q131,${my+17} 120,${my+17} Q109,${my+17} 107,${my-2}Z" fill="#D9566E" stroke="#1E2440" stroke-width="2"/><path d="M112,${my+11} Q120,${my+5} 128,${my+11} Q124,${my+16} 120,${my+16} Q116,${my+16} 112,${my+11}Z" fill="#F59AAA"/>`;break;
    case 'smile':m=`<path d="M111,${my} Q120,${my-1} 129,${my} Q127,${my+10} 120,${my+10} Q113,${my+10} 111,${my}Z" fill="#E26A80" stroke="#1E2440" stroke-width="1.8"/>`;break;
    case 'line':m=`<path d="M113,${my+1} Q120,${my+7} 127,${my+1}" fill="none" stroke="#1E2440" stroke-width="2.2" stroke-linecap="round"/>`;break;
    case 'o':m=`<ellipse cx="120" cy="${my+3}" rx="4.2" ry="5.4" fill="#D9566E" stroke="#1E2440" stroke-width="1.8"/>`;break;
    case 'frown':m=`<path d="M112,${my+6} Q120,${my-1} 128,${my+6}" fill="none" stroke="#1E2440" stroke-width="2.6" stroke-linecap="round"/>`;break;
    case 'shout':m=`<path d="M109,${my+9} Q120,${my-4} 131,${my+9} Q120,${my+6} 109,${my+9}Z" fill="#B8475C" stroke="#1E2440" stroke-width="2" stroke-linejoin="round"/>`;break;
    case 'tiny':m=`<path d="M115,${my-3} Q117.5,${my} 120,${my-3} Q122.5,${my} 125,${my-3}" fill="none" stroke="#1E2440" stroke-width="2" stroke-linecap="round"/>`;break;
    case 'flat':m=`<path d="M114,${my+2} L126,${my+2}" stroke="#1E2440" stroke-width="2.4" stroke-linecap="round"/>`;break}
  const blush=grey?'':`<ellipse cx="${120-sp-11}" cy="${ey+11}" rx="8" ry="4.6" fill="#F4A3B6" opacity=".85"/><ellipse cx="${120+sp+11}" cy="${ey+11}" rx="8" ry="4.6" fill="#F4A3B6" opacity=".85"/>`;
  const drop=(x,y,r,rot=0)=>`<path transform="translate(${x} ${y}) rotate(${rot})" d="M0,${-r*1.5} Q${r},0 ${r*.9},${r*.4} A${r} ${r} 0 1 1 ${-r*.9},${r*.4} Q${-r},0 0,${-r*1.5}Z" fill="#BFE0FA" stroke="#2B3A55" stroke-width="1.4"/>`;
  let fx='';
  switch(s.fx){
    case 'splash':fx=`<g class="bob">${drop(L-6,T+16,7,-35)}${drop(L-22,T+40,5,-70)}</g><g class="bob2">${drop(R+6,T+16,7,35)}${drop(R+22,T+40,5,70)}</g>`;break;
    case 'spark':fx=`<g class="bob" stroke="#F2B544" stroke-width="5" stroke-linecap="round"><path d="M${R-4},${T+4} l8,-16"/><path d="M${R+10},${T+18} l16,-10"/><path d="M${R+14},${T+36} l18,-2"/></g>`;break;
    case 'drop':fx=`<g class="bob2">${drop(R+26,B-2,6,20)}</g>`;break;
    case 'sweat':fx=`<g class="bob">${drop(R-2,T+8,6,25)}${drop(R+14,T+24,4.5,45)}</g>`;break;
    case 'mark':fx=`<g class="bob" stroke="#D2465E" stroke-width="3.2" stroke-linecap="round" fill="none"><path d="M${R-8},${T+2} q6,4 0,10 M${R-2},${T-4} q4,6 10,0 M${R+10},${T+2} q-6,4 0,10 M${R-2},${T+18} q4,-6 10,0"/></g>`;break;
    case 'steam':fx=`<g class="bob" fill="#fff" stroke="#9FB3C4" stroke-width="1.6"><circle cx="${L+4}" cy="${T-6}" r="9"/><circle cx="${L-8}" cy="${T-18}" r="6"/><circle cx="${R-4}" cy="${T-6}" r="9"/><circle cx="${R+8}" cy="${T-18}" r="6"/></g><g stroke="#D2465E" stroke-width="3.2" stroke-linecap="round" fill="none"><path d="M${R-26},${T+6} q6,4 0,10 M${R-20},${T} q4,6 10,0 M${R-8},${T+6} q-6,4 0,10 M${R-20},${T+22} q4,-6 10,0"/></g>`;break;
    case 'puddle':fx=`<g class="bob">${drop(L-18,B,5,0)}</g><g class="bob2">${drop(R+22,B-2,6,0)}${drop(R+38,B+2,3.6,0)}</g>`;break;
    case 'ask':fx=`<g class="bob"><circle cx="${R+8}" cy="${T-2}" r="15" fill="#fff" stroke="#9AA4AE" stroke-width="1.6"/><text x="${R+8}" y="${T+5}" text-anchor="middle" font-size="19" font-weight="800" fill="#6F7B86" font-family="Plus Jakarta Sans,sans-serif">?</text></g>`;break}
  const [hh,tt]=HOP[a];
  return `<defs><linearGradient id="${id}g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${fill1}"/><stop offset="1" stop-color="${fill2}"/></linearGradient><clipPath id="${id}c"><path d="${d}"/></clipPath></defs>
  <g class="dm" data-h="${hh}" data-t="${tt}" data-a="${a}" data-r="${r}" data-o="${Math.random()}"><g class="trail" opacity="0">${[6,4.6,3.3].map(q=>`<g class="tr">${drop(0,0,q)}</g>`).join('')}</g><ellipse class="shd" cx="120" cy="${B+8}" rx="${w+6}" ry="6" fill="#7d8a6a" opacity=".2"/>
  <g class="hop">${fx}<g class="sq"><path d="${d}" fill="url(#${id}g)"/>
  <g clip-path="url(#${id}c)"><path d="M${L-20},${B-H*.22} Q${120-w*.5},${B-H*.22-7} 120,${B-H*.2} T${R+20},${B-H*.22} V${B+20} H${L-20}Z" fill="${band}" opacity=".75"/>
  <ellipse cx="${120-w*.42}" cy="${T+H*.24}" rx="${w*.16}" ry="${Math.max(5,H*.07)}" transform="rotate(-32 ${120-w*.42} ${T+H*.24})" fill="#fff" opacity=".8"/><circle cx="${120-w*.2}" cy="${T+H*.14}" r="3" fill="#fff" opacity=".8"/></g>
  <path d="${d}" fill="none" stroke="#2B3A55" stroke-width="2.2" stroke-linejoin="round"/>
  <g class="face">${blush}${brows}<g class="blink" data-ey="${ey}">${eye(120-sp)}<g class="eR">${eye(120+sp)}</g></g><path class="wk" d="M${120+sp-8},${ey+1} Q${120+sp},${ey-7} ${120+sp+8},${ey+1}" fill="none" stroke="#1E2440" stroke-width="3.2" stroke-linecap="round" opacity="0"/>${m}</g></g></g></g>`;
}
// hareket: CSS yerine JS ile (sistemde "animasyonları azalt" açıksa CSS animasyonları durur).
// Damla sırayla küçük işler yapar: yerinde zıplar, zıplayarak gezinir, hızla kayar (arkasında damlalar),
// sallanır, göz kırpar, yayılıp toparlanır. Hangi işi ne sıklıkla yaptığı haline göre değişir.
const KF=[[0,1,1],[.1,1.13,.87],[.24,.92,1.1],[.5,1,1],[.72,.95,1.07],[.8,1.16,.84],[.9,.98,1.03],[1,1,1]];
const sqz=p=>{for(let i=1;i<KF.length;i++)if(p<=KF[i][0]){const[a0,x0,y0]=KF[i-1],[a1,x1,y1]=KF[i],f=(p-a0)/(a1-a0);return[x0+(x1-x0)*f,y0+(y1-y0)*f]}return[1,1]};
const hopY=p=>p<.12?0:p<.5?1-(1-(p-.12)/.38)**2:p<.8?1-((p-.5)/.3)**2:0;
const ease=p=>p<.5?2*p*p:1-(-2*p+2)**2/2;
// [iş, ağırlık] — haline göre
const ISLER=[
 [['gez',4],['kay',3],['hop',2],['salla',2],['kirp',2]],
 [['gez',4],['hop',2],['kirp',2],['salla',2],['kay',1]],
 [['gez',3],['salla',2],['hop',2],['kirp',1]],
 [['gez',4],['hop',3]],
 [['hop',4],['gez',2]],
 [['hop',4],['gez',2]],
 [['yay',3],['surun',3]],
 [['egil',3],['surun',1]]];
const SURE={gez:2.4,kay:1.3,hop:2,salla:1.6,kirp:1.2,yay:2.6,surun:3.4,egil:2.4};
const durum=new WeakMap();
function sec(a){const l=ISLER[a],top=l.reduce((t,x)=>t+x[1],0);let r=Math.random()*top;for(const[n,w]of l){if((r-=w)<0)return n}return l[0][0]}
function kare(n){
  const t=n/1000;
  document.querySelectorAll('.dm').forEach(g=>{
    const h=+g.dataset.h,T=+g.dataset.t,a=+g.dataset.a,R=+g.dataset.r,o=+g.dataset.o;
    let d=durum.get(g);
    if(!d){d={x:0,yon:1,is:'hop',t0:t,sure:1,from:0,to:0};durum.set(g,d)}
    let p=(t-d.t0)/d.sure;
    if(p>=1){
      d.x=d.to;d.is=R?sec(a):(a>=6?'yay':'hop');d.t0=t;p=0;
      d.sure=(SURE[d.is]||2)*(a===3||a>=4&&a<=5?.7:1);
      if(d.is==='hop'||d.is==='gez')d.sure=Math.max(1,Math.round(d.sure/T))*T;
      d.from=d.x;d.to=d.x;
      if(d.is==='gez'||d.is==='surun'){d.to=Math.max(-R,Math.min(R,d.x+(Math.random()<.5?-1:1)*R*(.4+Math.random()*.6)));}
      if(d.is==='kay'){const yon=d.x>0?-1:1;d.to=yon*R*(.6+Math.random()*.4)}
      if(d.to!==d.from)d.yon=Math.sign(d.to-d.from);
    }
    let x=d.x,y=0,sx=1,sy=1,rot=0,iz=0,goz=0;
    const hp=((t-d.t0)/T)%1;
    switch(d.is){
      case 'hop':y=hopY(hp)*h;[sx,sy]=sqz(hp);break;
      case 'gez':x=d.from+(d.to-d.from)*p;y=hopY(hp)*Math.max(h,10);[sx,sy]=sqz(hp);rot=d.yon*5;goz=d.yon;break;
      case 'kay':{goz=d.yon;
        if(p<.22){const q=p/.22;sx=1+.12*q;sy=1-.12*q;rot=-d.yon*7*q}
        else if(p<.62){const q=(p-.22)/.4;x=d.from+(d.to-d.from)*ease(q);sx=1.12+.26*Math.sin(q*Math.PI);sy=.88-.1*Math.sin(q*Math.PI);rot=d.yon*12*Math.sin(q*Math.PI);iz=Math.sin(q*Math.PI)}
        else{const q=(p-.62)/.38;x=d.to;const w=Math.sin(q*Math.PI*3)*(1-q);sx=1-.08*w;sy=1+.08*w;rot=-d.yon*6*w}
        break}
      case 'salla':rot=Math.sin(p*Math.PI*4)*10*(1-p*.6);y=Math.abs(Math.sin(p*Math.PI*4))*4;break;
      case 'kirp':rot=6*Math.sin(p*Math.PI);break;
      case 'yay':{const q=Math.sin(p*Math.PI);sx=1+.24*q;sy=1-.3*q;break}
      case 'surun':x=d.from+(d.to-d.from)*ease(p);{const w=Math.sin(p*Math.PI*6);sx=1.1+.05*w;sy=.88-.05*w}goz=d.yon;break;
      case 'egil':rot=Math.sin(p*Math.PI*2)*7;break;
    }
    if(a===5)x+=Math.sin(t*36)*2.5;
    g.querySelector('.hop').setAttribute('transform',`translate(${x} ${-y})`);
    g.querySelector('.sq').setAttribute('transform',`translate(120 206) rotate(${rot}) scale(${sx} ${sy}) translate(-120 -206)`);
    d.goz=(d.goz||0)+((goz||0)*5-(d.goz||0))*.12;
    g.querySelector('.face').setAttribute('transform',`translate(${d.goz} 0)`);
    const k=1-.32*(y/Math.max(h,10));g.querySelector('.shd').setAttribute('transform',`translate(${x} 0) translate(120 208) scale(${k*sx} ${k}) translate(-120 -208)`);
    const tr=g.querySelector('.trail');tr.setAttribute('opacity',iz.toFixed(2));
    tr.querySelectorAll('.tr').forEach((e,i)=>e.setAttribute('transform',`translate(${120+x-d.yon*(92+i*20)} ${196-i*6-Math.sin(t*12+i)*3})`));
    const kirp=d.is==='kirp'&&p>.2&&p<.8;
    g.querySelector('.eR').setAttribute('opacity',kirp?0:1);g.querySelector('.wk').setAttribute('opacity',kirp?1:0);
    const b=g.querySelector('.blink'),ey=+b.dataset.ey,bl=((t+o*5)%4.6)<.13?.12:1;
    b.setAttribute('transform',`translate(0 ${ey}) scale(1 ${bl}) translate(0 ${-ey})`);
    g.querySelectorAll('.bob,.bob2').forEach((e,i)=>e.setAttribute('transform',`translate(0 ${-5*(.5-.5*Math.cos((t+i*.6)*3.5))})`));
  });
  requestAnimationFrame(kare);
}
requestAnimationFrame(kare);
