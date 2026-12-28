/* Weight plates, body areas, and the answers the prototype remembers. */

/* ---------- answers: change them in the prototype and later screens follow ---------- */
const Q={goal:0,level:1,days:[0,2,4],min:45,equip:new Set(['Barbell','Dumbbells','Bench','Cable','Machines','Pull-up bar']),focus:['shoulders','glutes'],hurt:['Knee'],lifts:[{id:'ex-legs-back-squat',w:'55',r:'8'},{id:'ex-chest-bench-press',w:'50',r:'8'}],plans:0};
const DAYS=['Mon','Tue','Wed','Thu','Fri','Sat','Sun'],DAYL=['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
const KIT=[['Barbell','ex-chest-bench-press'],['Dumbbells','ex-arms-db-curl'],['Bench','ex-chest-db-fly'],['Cable','ex-chest-cable-fly'],['Machines','ex-legs-leg-press'],['Pull-up bar','ex-back-pull-up'],['Dip station','ex-chest-dip'],['Bands','ex-arms-band-curl'],['Smith machine','ex-legs-smith-squat'],['Trap bar','ex-legs-trap-bar-deadlift'],['Suspension','ex-arms-suspension-curl']];
const MAXFOCUS=3;
const flip=(a,x)=>a.includes(x)?a.filter(y=>y!==x):[...a,x];
/* one tap = one change; returns true when the screen must be drawn again */
function act(q){
  const k=q.slice(0,q.indexOf(':')),v=q.slice(q.indexOf(':')+1);
  if(k==='goal'||k==='level'||k==='min'||k==='plans')Q[k]=+v;
  if(k==='day'){const n=flip(Q.days,+v);if(n.length&&n.length<7)Q.days=n.sort();Q.full=n.length===7}
  if(k==='kit')Q.equip.has(v)?Q.equip.delete(v):Q.equip.add(v);
  if(k==='gym')Q.equip=Q.equip.size===KIT.length?new Set():new Set(KIT.map(x=>x[0]));
  if(k==='focus'&&(Q.focus.includes(v)||Q.focus.length<MAXFOCUS))Q.focus=flip(Q.focus,v);
  if(k==='hurt')Q.hurt=v==='none'?[]:flip(Q.hurt,v);
  if(k==='drop')Q.lifts.splice(+v,1);
  if(k==='lift')Q.lifts.push({id:v,w:'',r:''});
  return true;
}
const listOf=a=>a.length<2?a.join(''):a.slice(0,-1).join(', ')+' and '+a.at(-1);

/* ---------- plates ---------- */
const disc=(txt,c='d0',s=46,cls='')=>`<span class="disc ${c} ${cls}" style="width:${s}px;height:${s}px;font-size:${s*.34}px">${txt}</span>`;
/* the week as a loaded bar: training days are plates, rest days are gaps on the bar */
const weekBar=(days,look,label)=>`<div class="wbar" role="img" aria-label="${label}">${DAYS.map((d,k)=>{const l=days.includes(k)?look(k):null;return `<div>${l?disc(l[0],l[1],44,l[2]||''):'<i></i>'}<span>${d}</span></div>`}).join('')}</div>`;
/* badge: a plate with a number; unearned ones show progress round the rim */
const medal=(big,small,c,pct=100,s=96)=>{const C=2*Math.PI*44;return pct>=100
 ?`<span class="disc ${c} medal" style="width:${s}px;height:${s}px"><b class="num n" style="font-size:${big.length>3?21:28}px">${big}</b><small>${small}</small></span>`
 :`<span class="medal off" style="width:${s}px;height:${s}px"><svg width="${s}" height="${s}" viewBox="0 0 96 96" aria-hidden="true"><circle cx="48" cy="48" r="44" fill="none" stroke="var(--fill)" stroke-width="6"/><circle cx="48" cy="48" r="44" fill="none" stroke="var(--text2)" stroke-width="6" stroke-linecap="round" stroke-dasharray="${C*pct/100} ${C}" transform="rotate(-90 48 48)"/></svg><b class="num n" style="font-size:${big.length>3?20:26}px">${big}</b><small>${small}</small></span>`};
/* sore areas: the joint itself is tinted, clipped to the body, so its outline stays visible */
const LOWB='M89 150 Q86 176 91 196 L99 197 L99 152 Z';
const AREA={Neck:['front','50 6 100 100','E100,60,13,9'],Shoulder:['front','30 44 140 140',DELT],Elbow:['front','-6 104 116 116','E50,165,13,15'],Wrist:['front','-16 164 104 104','E39,217,12,10'],'Lower back':['back','48 120 104 104',LOWB],Hip:['front','42 150 116 116','E74,204,15,17'],Knee:['front','46 256 108 108','E79,314,15,17'],Ankle:['front','46 338 108 108','E77,398,14,11']};
let areaN=0;
const area=(k,s)=>{const [v,vb,d]=AREA[k],id='bd'+(++areaN),half=shp(d,'var(--f3)','var(--f3)',1.5);return fig(v,{},[],{vb,h:s,w:s,slice:true,label:k}).replace('</svg>',`<clipPath id="${id}"><path d="${SIL}"/><path d="${SIL}" transform="translate(200 0) scale(-1 1)"/></clipPath><g clip-path="url(#${id})" opacity=".9">${half}<g transform="translate(200 0) scale(-1 1)">${half}</g></g></svg>`)};
