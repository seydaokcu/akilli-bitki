// Su maskotu: kafası cam fanus olan, tulumlu bahçıvan. Kaynak: kullanıcının gönderdiği artifact.
// SuMaskot.make(el,id,sabitSeviye) bir örnek kurar; SuMaskot.draw(M,t,dt) her karede çizer.
window.SuMaskot=(()=>{
const NAVY='#13314f',RIM='#58b4e3',DEN='#3f7fb3',DEN2='#25597f',BOOT='#ffc23d',BOOT2='#d9961a';
const MOODS=[
  {n:'Öfkeli',c:'#d2382c',r:'%0–10',d:'Gözleri >< olmuş, yumrukları havada, tepinip ağlıyor. Sabrı tükendi.',lv:5},
  {n:'Kızgın',c:'#e86a3a',r:'%10–25',d:'Kollarını kavuşturmuş, yanaklarını şişirip surat asıyor, ayağını yere vuruyor.',lv:18},
  {n:'Endişeli',c:'#e9a23b',r:'%25–41',d:'Elleri yüzünde, gözleri dolu dolu, terliyor. Filiz boynunu büküyor.',lv:33},
  {n:'Keyifli',c:'#2fa7e0',r:'%41–61',d:'Göz kırpıp başparmağını kaldırıyor, seni gözleriyle izliyor.',lv:51},
  {n:'Mutlu',c:'#2c9b7a',r:'%61–87',d:'Bir eli belinde, öbürüyle el sallıyor, etrafında kalpler uçuşuyor.',lv:74},
  {n:'Coşkulu',c:'#3d9b52',r:'%87–100',d:'Yıldız gözler, kollar havada, zıplıyor. Etrafında ışıltılar.',lv:95}];
const MSG=['Depo %{p}! Sabrım tükendi, hemen su!','Depo %{p}. Hıh, küstüm! Doldur şunu.','Su azalıyor, yakında doldursan iyi olur.','Her şey yolunda, su yeterli.','Bol su var, bitki de ben de keyifliyiz.','Ağzıma kadar doluyum, yaşasın!'];
const TOUCH=[['Su ver!!','Hıııh!','Önce pompa!'],['Küstüm!','Hıh!'],['Ay… su azaldı ama.','Biraz su?'],['Selam!','Hihi!'],['Hihi, gıdıklanıyorum!','Seni seviyorum!'],['Yaşasın!','Bir daha!','Dolu doluyum!']];
// her parametre için 6 poz değeri: öfkeli, kızgın, endişeli, keyifli, mutlu, coşkulu
const P={
 la1:[70,10,30,12,35,155],la2:[100,-100,-190,-8,-60,10],ra1:[70,10,30,70,150,155],ra2:[100,-100,-190,100,20,10],
 ll1:[6,4,-6,4,6,16],ll2:[0,0,8,0,0,-36],
 open:[1,.78,1.08,1,1,1],xe:[1,0,0,0,0,0],hap:[0,0,0,0,1,0],wink:[0,0,0,1,0,0],star:[0,0,0,0,0,1],
 ba:[26,20,-20,-4,-4,-4],bo:[1,1,1,0,0,0],by:[6,6,-3,-6,-6,-6],
 mw:[8,7,6,8,9,11],mc:[-4,-4,-3,5,8,10],mo:[1,0,.5,0,1,1],pout:[0,1,0,0,0,0],tongue:[0,0,0,0,.8,1],
 ck:[.95,.95,.7,.8,.9,1],cat:[0,0,0,1,0,0],bloom:[0,0,0,0,.55,1],puff:[1.25,1.45,1,1.05,1.1,1.1],fl:[.6,.3,0,0,0,0],vein:[1,1,0,0,0,0],tear:[1,0,.9,0,0,0],
 sw:[0,0,1,0,0,0],st:[1,.45,0,0,0,0],spk:[0,0,0,.25,.4,1],hrt:[0,0,0,0,1,.4],dr:[80,64,42,8,0,-6],lh:[30,38,58,105,118,125],
 wave:[0,0,0,0,26,8],jump:[0,0,0,0,0,22],bob:[0,0,0,1.5,2.5,0],stomp:[1,.8,0,0,0,0],sps:[15,9,0,0,0,0],shake:[2,.6,.5,0,0,0],
 fsh:[1,0,0,0,0,0],tilt:[0,-6,8,-7,7,0],sway:[0,0,2,1.5,4,2],fist:[1,1,0,0,0,0],thumb:[0,0,0,1,0,0],an:[.8,.6,.15,0,0,0]};
const pv=(k,m)=>{const a=P[k],i=Math.min(4,Math.max(0,Math.floor(m))),f=Math.min(1,Math.max(0,m-i));return a[i]+(a[i+1]-a[i])*f};
const MAP=[[0,0],[8,0],[13,1],[22,1],[28,2],[38,2],[44,3],[58,3],[64,4],[84,4],[90,5],[100,5]];
const moodOf=l=>{for(let i=1;i<MAP.length;i++)if(l<=MAP[i][0]){const a=MAP[i-1],b=MAP[i];return a[1]+(b[1]-a[1])*(l-a[0])/(b[0]-a[0])}return 5};
const idxOf=l=>l<10?0:l<25?1:l<41?2:l<61?3:l<87?4:5;
const lerp=(a,b,f)=>a+(b-a)*f;
const mix=(c1,c2,f)=>c1.map((v,i)=>Math.round(lerp(v,c2[i],f)));
const ss=x=>{x=Math.min(1,Math.max(0,(x-.4)/.2));return x*x*(3-2*x)};
const reduced=false;

function svg(id){
  const J=`url(#${id}j)`;
  const cap=(x,y,w,h)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${w/2}" fill="${J}" stroke="${RIM}" stroke-width="3"/>`;
  const arm=s=>`<g class="a${s}">${cap(-7.5,-5,15,24)}<g class="f${s}">${cap(-7,-4,14,22)}<g transform="translate(0 20)">
    <rect class="th" x="-3.4" y="3" width="6.8" height="12" rx="3.4" fill="#bdeafb" stroke="${RIM}" stroke-width="2.6"/>
    <circle r="9" fill="${J}" stroke="${RIM}" stroke-width="3"/><circle cx="-2.6" cy="-3" r="2.2" fill="#fff" opacity=".7"/>
    <path class="kn" d="M-5 -.5 Q0 2.5 5 -.5" stroke="${RIM}" stroke-width="2" fill="none" stroke-linecap="round"/></g></g></g>`;
  const leg=s=>`<g class="g${s}">${cap(-8.5,-6,17,20)}<g class="k${s}">${cap(-8,-4,16,16)}
    <g transform="translate(0 9)${s==='r'?' scale(-1 1)':''}"><path d="M-10 0 L10 0 Q12 0 12 4 L12 14 Q12 21 5 21 L-12 21 Q-20 21 -19 14 Q-18 9 -11 8 L-12 3 Q-12 0 -10 0Z" fill="${BOOT}" stroke="${BOOT2}" stroke-width="3" stroke-linejoin="round"/>
    <path d="M-15 12 Q-14 10 -11 10" stroke="#fff" stroke-width="2.4" fill="none" stroke-linecap="round" opacity=".8"/></g></g></g>`;
  const star=(x,y,s)=>`<path class="spk" data-b="translate(${x} ${y})" d="M0 ${-s} Q${s*.18} ${-s*.18} ${s} 0 Q${s*.18} ${s*.18} 0 ${s} Q${-s*.18} ${s*.18} ${-s} 0 Q${-s*.18} ${-s*.18} 0 ${-s}Z" fill="#fff6b8"/>`;
  const eye=(c,sd)=>`<g class="${c}"><g class="eo"><ellipse rx="13.5" ry="15.5" fill="${NAVY}"/><ellipse cx="0" cy="8" rx="8" ry="4.6" fill="#3f8fd0" opacity=".9"/>
      <circle cx="-4.5" cy="-6" r="5.8" fill="#fff"/><circle cx="5" cy="5" r="2.5" fill="#fff"/><circle class="tw" cx="5.5" cy="-7" r="1.7" fill="#fff"/></g>
    <path class="ea" d="M-11 3 Q0 -9 11 3" stroke="${NAVY}" stroke-width="4.5" fill="none" stroke-linecap="round"/>
    <path class="ex" d="${sd?'M8 -8 L-7 0 L8 8':'M-8 -8 L7 0 L-8 8'}" stroke="${NAVY}" stroke-width="4.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
    <path class="es" d="M0 -12 L3.4 -4 L12 -3.6 L5.4 2 L7.6 10.6 L0 6 L-7.6 10.6 L-5.4 2 L-12 -3.6 L-3.4 -4Z" fill="#ffe35c" stroke="${NAVY}" stroke-width="3" stroke-linejoin="round"/>
    <path class="tr" d="${sd?'M8 12 Q12 20 8 25 Q4 20 8 12Z':'M-8 12 Q-12 20 -8 25 Q-4 20 -8 12Z'}" fill="#d6f6ff" stroke="#fff" stroke-width="1.5"/></g>`;
  const heart=`<path d="M0 4 C-8 -2 -5 -10 0 -6 C5 -10 8 -2 0 4Z" fill="#ff8fb1" stroke="#fff" stroke-width="1.5"/>`;
  return `<svg viewBox="-10 22 260 274" aria-hidden="true"><defs>
<clipPath id="${id}c"><ellipse cx="120" cy="122" rx="68" ry="60"/></clipPath>
<linearGradient id="${id}w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6fd3f6"/><stop offset="1" stop-color="#2a7fd0"/></linearGradient>
<linearGradient id="${id}j" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d2f3fd"/><stop offset="1" stop-color="#8ed4f2"/></linearGradient>
<radialGradient id="${id}g" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#fff" stop-opacity=".22"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>
<circle cx="120" cy="160" r="135" fill="url(#${id}g)"/>
${[0,1,2,3,4].map(i=>`<circle class="amb" r="${2+i%3*1.6}" fill="none" stroke="#fff" stroke-width="1.4" opacity="0"/>`).join('')}
<ellipse class="shd" cx="120" cy="277" rx="44" ry="6.5" fill="#000" opacity=".22"/>
<g class="all">
 <g>${[0,1,2].map(()=>`<g class="puf"><circle r="9" fill="#fff"/><circle cx="9" cy="3" r="7" fill="#fff"/><circle cx="-8" cy="4" r="6" fill="#fff"/></g>`).join('')}</g>
 <g>${[0,1].map(()=>`<g class="ht">${heart}</g>`).join('')}</g>
 <g transform="translate(120 178) scale(.9) translate(-120 -178)">${leg('l')}${leg('r')}
 <path d="M120 170 C141 170 150 186 150 207 C150 230 140 240 120 240 C100 240 90 230 90 207 C90 186 99 170 120 170Z" fill="${J}" stroke="${RIM}" stroke-width="3.5"/>
 <path d="M95 206 L145 206 L147 232 Q147 245 135 245 L124 245 L120 239 L116 245 L105 245 Q93 245 93 232Z" fill="${DEN}" stroke="${DEN2}" stroke-width="3" stroke-linejoin="round"/>
 <rect x="103" y="193" width="34" height="21" rx="8" fill="${DEN}" stroke="${DEN2}" stroke-width="3"/>
 <path d="M106 195 L100 180 M134 195 L140 180" stroke="${DEN}" stroke-width="6.5" stroke-linecap="round"/>
 <circle cx="106" cy="197" r="3.4" fill="${BOOT}"/><circle cx="134" cy="197" r="3.4" fill="${BOOT}"/>
 <path d="M120 211 C113 206 113 199 117.5 199 C119 199 120 200.5 120 201.5 C120 200.5 121 199 122.5 199 C127 199 127 206 120 211Z" fill="#ff8fb1"/></g>
 <g class="hd">
  <ellipse class="glass" cx="120" cy="122" rx="68" ry="60"/>
  <g clip-path="url(#${id}c)"><path class="w2" fill="#9ee2f8" opacity=".7"/><path class="w1" fill="url(#${id}w)"/>
   ${[0,1,2,3].map(i=>`<circle class="bb" r="${3+i%2*2}" fill="#fff" opacity="0"/>`).join('')}
   <ellipse class="flush" cx="120" cy="132" rx="68" ry="60" fill="#ff5a4a" opacity="0"/></g>
  <ellipse class="rim" cx="120" cy="122" rx="68" ry="60" fill="none" stroke-width="4"/>
  <path d="M66 110 Q70 80 100 66" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round" opacity=".8"/>
  <circle cx="64" cy="128" r="4.5" fill="#fff" opacity=".8"/><circle cx="168" cy="98" r="3" fill="#fff" opacity=".6"/>
  <ellipse class="ck" cx="79" cy="148" fill="#ff9db0"/><ellipse class="ck" cx="161" cy="148" fill="#ff9db0"/><path class="bls" d="M72 146 l-3 5 M79 146 l-3 5 M86 146 l-3 5 M155 146 l-3 5 M162 146 l-3 5 M169 146 l-3 5" stroke="#ff6f8e" stroke-width="1.8" stroke-linecap="round"/>
  ${eye('el',0)}${eye('er',1)}
  <path class="bl" d="M-9 0 L9 0" stroke="${NAVY}" stroke-width="4.5" stroke-linecap="round"/>
  <path class="br" d="M-9 0 L9 0" stroke="${NAVY}" stroke-width="4.5" stroke-linecap="round"/>
  <g class="mg"><path class="m" fill="${NAVY}" stroke="${NAVY}" stroke-width="4" stroke-linejoin="round"/>
   <ellipse class="tg" fill="#ff7b93"/>
   <path class="cm" d="M-8 -1 Q-4 5 0 0 Q4 5 8 -1" stroke="${NAVY}" stroke-width="3.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
   <path class="pt" d="M-8 1 Q-4 -3.5 0 1 Q4 -3.5 8 1" stroke="${NAVY}" stroke-width="4" fill="none" stroke-linecap="round" stroke-linejoin="round"/></g>
  <path class="sw" d="M178 80 Q186 92 178 98 Q170 92 178 80Z" fill="#d6f6ff" stroke="#fff" stroke-width="2"/>
  <path class="vn" d="M-6 -2 Q-2 -2 -2 -6 M2 -6 Q2 -2 6 -2 M6 2 Q2 2 2 6 M-2 6 Q-2 2 -6 2" stroke="#ff4b5c" stroke-width="3.2" fill="none" stroke-linecap="round"/>
  <g class="sp"><path class="stem" d="M0 0 C0 -8 1 -14 0 -20" stroke-width="3.5" fill="none" stroke-linecap="round"/>
   <path class="lf" d="M0 -15 C-6 -27 -22 -26 -25 -16 C-16 -10 -6 -10 0 -15Z"/><path class="lf" d="M0 -18 C6 -32 25 -30 27 -20 C17 -13 6 -13 0 -18Z"/>
   <g class="fw" transform="translate(0 -21)">${[0,72,144,216,288].map(a=>`<ellipse rx="4.6" ry="7" cy="-7" transform="rotate(${a})" fill="#ffb3cf" stroke="#ff86ad" stroke-width="1.4"/>`).join('')}<circle r="4.2" fill="#ffd84d"/></g></g>
 </g>
 <g transform="translate(120 178) scale(.9) translate(-120 -178)">${arm('l')}${arm('r')}</g>
 ${star(18,80,9)}${star(222,62,11)}${star(232,170,7)}${star(6,190,8)}
</g></svg>`;
}

function make(el,id,fixed){
  el.innerHTML=svg(id);
  const q=s=>el.querySelector(s),qa=s=>[...el.querySelectorAll(s)];
  const lv=fixed!=null?fixed:62;
  return{fixed,m:moodOf(lv),lvl:lv,fury:0,squish:0,slosh:0,pump:0,gx:0,gy:0,tgx:0,tgy:0,blinkT:1+Math.random()*3,blinkS:0,seed:Math.random()*6,
    r:{all:q('.all'),hd:q('.hd'),al:q('.al'),fl:q('.fl'),ar:q('.ar'),fr:q('.fr'),gl:q('.gl'),kl:q('.kl'),gr:q('.gr'),kr:q('.kr'),
      th:qa('.th'),kn:qa('.kn'),glass:q('.glass'),rim:q('.rim'),w1:q('.w1'),w2:q('.w2'),bb:qa('.bb'),flush:q('.flush'),ck:qa('.ck'),
      el:q('.el'),er:q('.er'),eo:qa('.eo'),ea:qa('.ea'),ex:qa('.ex'),es:qa('.es'),tr:qa('.tr'),eell:qa('.eo ellipse:first-child'),bl:q('.bl'),br:q('.br'),
      m:q('.m'),tg:q('.tg'),cm:q('.cm'),bls:q('.bls'),tw:qa('.tw'),fw:q('.fw'),amb:qa('.amb'),pt:q('.pt'),mg:q('.mg'),vn:q('.vn'),ht:qa('.ht'),
      sw:q('.sw'),sp:q('.sp'),stem:q('.stem'),lf:qa('.lf'),puf:qa('.puf'),spk:qa('.spk'),shd:q('.shd')}};
}

function wave(y0,t,amp,ph){let d=`M50 ${y0.toFixed(1)}`;for(let x=50;x<=190;x+=7)d+=`L${x} ${(y0+Math.sin(x*.07+t*2.4+ph)*amp+Math.sin(x*.12-t*1.7+ph)*amp*.4).toFixed(1)}`;return d+'L190 200L50 200Z'}

function draw(M,t,dt){
  const r=M.r,m=M.m,f=M.fury,k=reduced?.25:1,s=M.seed,v=n=>pv(n,m),A=(e,n,x)=>e.setAttribute(n,x),F=x=>x.toFixed(1),O=x=>Math.max(0,Math.min(1,x)).toFixed(2);
  M.blinkT-=dt;if(M.blinkT<0){M.blinkT=2+Math.random()*3.5;M.blinkS=.14}
  const bk=(M.blinkS-=dt)>0?.08:1;
  M.squish*=Math.pow(.015,dt);M.slosh*=Math.pow(.25,dt);
  M.gx+=(M.tgx-M.gx)*Math.min(1,dt*6);M.gy+=(M.tgy-M.gy)*Math.min(1,dt*6);
  // gövde: nefes, zıplama, titreme, dokunma esnemesi
  const jp=Math.max(0,Math.sin(t*5+s)),jump=v('jump')*jp*k,bob=v('bob')*Math.abs(Math.sin(t*3.2+s))*k;
  const shake=v('shake')*(1+f*1.5)*Math.sin(t*38)*k,sq=M.squish*Math.cos((1-M.squish)*16);
  const land=v('jump')/22*(1-jp)*.06,br=.014*Math.sin(t*2.4+s)*k;
  A(r.all,'transform',`translate(${F(shake)} ${F(-jump-bob)}) translate(120 276) scale(${(1+.1*sq+land-br*.5).toFixed(3)} ${(1-.14*sq-land+br).toFixed(3)}) translate(-120 -276)`);
  A(r.shd,'rx',F(40-jump*.9));A(r.shd,'opacity',(.22-jump*.005).toFixed(2));
  // bacaklar
  const l1=v('ll1'),l2=v('ll2'),stp=v('stomp')*k,sp=v('sps')+f*5,liftL=Math.max(0,Math.sin(t*sp))*6*stp,liftR=Math.max(0,Math.sin(t*sp+Math.PI))*6*stp;
  A(r.gl,'transform',`translate(109 ${F(236-liftL)}) rotate(${F(l1)})`);A(r.kl,'transform',`translate(0 12) rotate(${F(l2)})`);
  A(r.gr,'transform',`translate(131 ${F(236-liftR)}) rotate(${F(-l1)})`);A(r.kr,'transform',`translate(0 12) rotate(${F(-l2)})`);
  // kollar
  const fs=v('fsh')*Math.sin(t*22)*9*k,wv=v('wave')*Math.sin(t*8+s)*k;
  A(r.al,'transform',`translate(97 186) rotate(${F(v('la1')+fs*.4+v('wave')*.3*Math.sin(t*8+s+1)*k)})`);A(r.fl,'transform',`translate(0 17) rotate(${F(v('la2')+fs)})`);
  A(r.ar,'transform',`translate(143 186) rotate(${F(-(v('ra1')+fs*.4))})`);A(r.fr,'transform',`translate(0 17) rotate(${F(-(v('ra2')+fs+wv))})`);
  r.kn.forEach(e=>A(e,'opacity',O(v('fist'))));
  A(r.th[0],'opacity',0);A(r.th[1],'opacity',O(v('thumb')));
  // kafa ve su
  const tilt=v('tilt')+v('sway')*Math.sin(t*2.1+s)*k;
  A(r.hd,'transform',`rotate(${F(tilt)} 120 176)`);
  const y0=182-M.lvl/100*116,amp=(2.2+M.slosh*6+M.pump*2)*(reduced?.4:1);
  A(r.w1,'d',wave(y0,t,amp,0));A(r.w2,'d',wave(y0-3,t*1.15,amp*1.1,2));
  r.bb.forEach((b,i)=>{const h=Math.max(10,182-y0),p=((t*45+i*h/4)%h);A(b,'cx',F(92+i*18+Math.sin(t*3+i)*4));A(b,'cy',F(182-p));A(b,'opacity',O(M.pump*.8*(1-p/h)))});
  const an=Math.min(1,v('an')*(1+f*.3));
  A(r.glass,'fill',`rgba(${mix([226,247,255],[255,220,214],an)},.62)`);
  A(r.rim,'stroke',`rgb(${mix([88,180,227],[232,118,104],an)})`);
  A(r.flush,'opacity',O(v('fl')*(1+f*.6)*.45));
  const pf=v('puff');A(r.bls,'opacity',O(v('ck')*.85));r.ck.forEach(c=>{A(c,'opacity',O(v('ck')));A(c,'rx',F(10*pf));A(c,'ry',F(6.2*pf))});
  // gözler
  const op=v('open')*bk,hp=ss(v('hap')),wk=ss(v('wink')),stE=ss(v('star')),xe=ss(v('xe')),hR=Math.max(hp,wk);
  [r.el,r.er].forEach((e,i)=>A(e,'transform',`translate(${F((i?144:96)+M.gx)} ${F(130+M.gy)})`));
  r.eell.forEach(e=>A(e,'ry',(15.5*op).toFixed(2)));
  r.tw.forEach((e,i)=>A(e,'opacity',O(.4+.6*Math.abs(Math.sin(t*2.6+i)))));
  A(r.eo[0],'opacity',O(1-hp-stE-xe));A(r.eo[1],'opacity',O(1-hR-stE-xe));
  A(r.ea[0],'opacity',O(hp));A(r.ea[1],'opacity',O(hR));
  r.ex.forEach(e=>A(e,'opacity',O(xe)));
  r.es.forEach(e=>{A(e,'opacity',O(stE));A(e,'transform',`scale(${(.9+.12*Math.sin(t*9)).toFixed(2)})`)});
  r.tr.forEach(e=>{A(e,'opacity',O(v('tear')));A(e,'transform',`translate(0 ${F((t*10)%8)})`)});
  const ba=v('ba')+f*6,by=v('by')+f*2,bo=v('bo');
  A(r.bl,'transform',`translate(${F(96+M.gx*.5)} ${F(105+by)}) rotate(${F(ba)})`);A(r.br,'transform',`translate(${F(144+M.gx*.5)} ${F(105+by)}) rotate(${F(-ba)})`);
  A(r.bl,'opacity',O(bo));A(r.br,'opacity',O(bo));
  // ağız
  const w=v('mw'),c=v('mc'),o=v('mo'),pt=ss(v('pout')),ct=ss(v('cat'));
  A(r.m,'d',`M${F(-w)} 0 Q0 ${F(2*c)} ${F(w)} 0 Q0 ${F(2*c*(1-o*.85))} ${F(-w)} 0Z`);
  A(r.m,'opacity',O(1-pt-ct));A(r.cm,'opacity',O(ct));A(r.pt,'opacity',O(pt));
  A(r.tg,'cx',0);A(r.tg,'cy',F(c*1.05));A(r.tg,'rx',F(w*.45));A(r.tg,'ry',3);A(r.tg,'opacity',O(v('tongue')));
  A(r.mg,'transform',`translate(${F(120+M.gx*.4)} 154)`);
  A(r.sw,'opacity',O(v('sw')));A(r.sw,'transform',`translate(0 ${F((t*12)%12)})`);
  A(r.vn,'opacity',O(v('vein')));A(r.vn,'transform',`translate(172 76) scale(${(1+.18*Math.abs(Math.sin(t*(6+f*4))))*1.1})`);
  // filiz
  const lh=v('lh');
  A(r.sp,'transform',`translate(120 64) rotate(${F(v('dr')+Math.sin(t*3+s)*(1+hp*5+stE*5)*k)})`);
  A(r.stem,'stroke',`hsl(${F(lh)} 45% 36%)`);r.lf.forEach(e=>A(e,'fill',`hsl(${F(lh)} 60% 47%)`));
  // buhar, kalpler, ışıltılar
  const bl=v('bloom');A(r.fw,'transform',`translate(0 -21) scale(${(bl*(1+.06*Math.sin(t*4))).toFixed(2)}) rotate(${F(t*20*k)})`);A(r.fw,'opacity',O(bl*3));
  r.amb.forEach((b,i)=>{const ph=(t*.12+i/5)%1;A(b,'cx',F([30,200,60,180,120][i]+Math.sin(t+i*2)*8));A(b,'cy',F(270-ph*230));A(b,'opacity',O(Math.sin(ph*Math.PI)*.45))});
  const st=v('st');
  r.puf.forEach((p,i)=>{const ph=(t*.7+i/3)%1,x=i===1?120:i===0?44:196;A(p,'transform',`translate(${F(x+Math.sin(ph*6+i)*6)} ${F(72-ph*45)}) scale(${(.5+ph*.7).toFixed(2)})`);A(p,'opacity',O(st*(1-ph)*.85))});
  const hv=v('hrt');
  r.ht.forEach((h,i)=>{const ph=(t*.45+i*.5)%1,x=i?186:52;A(h,'transform',`translate(${F(x+Math.sin(ph*7+i)*7)} ${F(130-ph*70)}) scale(${(.8+ph*.5).toFixed(2)})`);A(h,'opacity',O(hv*Math.sin(ph*Math.PI)))});
  r.spk.forEach((e,i)=>{A(e,'transform',`${e.dataset.b} scale(${(.55+.45*Math.sin(t*5+i*1.7)).toFixed(2)})`);A(e,'opacity',O(v('spk')))});
}
// --- uygulama ---
return{MOODS,MSG,TOUCH,make,draw,moodOf,idxOf};
})();
