/* The page around the screens: gallery, prototype player, light and dark. */
/* id, name, what it does, native parts (iPhone / Android, with the Flutter widget) */
const SEC=[
['start','Start','From first open to a plan','Seven short questions instead of nine. Language moved to the welcome screen, and days and session length share one step.',[
 ['welcome','Welcome','The only screen before sign-in. A muted video plays behind.','Full-screen video, language menu'],
 ['signin','Sign in','One photo, one reason to sign in. Apple and Google first.','Official Apple and Google buttons'],
 ['email','Email account','The error says exactly what to fix, under the field.','Text field with autofill (CupertinoTextField, TextFormField)'],
 ['health','Health note','Must be accepted. Same meaning as today, easier to read.','Grouped list, pinned button'],
 ['consent','Health data','One explicit yes, with what it means for you.','Grouped list, pinned button'],
 ['goal','Goal','Four photos, one tap.','Large picture buttons, progress bar in the header'],
 ['level','Experience','The bar gets heavier as you go up.','Option rows'],
 ['days','Days and time','Choose the exact days. The coach answers as you tap.','Toggle buttons, segmented control'],
 ['equip','Equipment','A photo for each. Full gym selects everything.','Image grid'],
 ['focus','Focus muscles','Up to 3. Says plainly that Pro uses them.','Image grid'],
 ['limits','Limitations','The sore joint lights up, and the body stays visible.','Image grid, text area'],
 ['strength','Known lifts','Add or remove any lift.','Number keyboard fields'],
 ['addlift','Add a lift','Popular ones first, then search all weighted exercises.','Bottom sheet with search'],
 ['building','Building','The bar loads while the real steps tick off.','Progress list'],
 ['ready','Plan ready','Where it takes you, the eight weeks, then the first week.','Scroll view, grouped lists'],
 ['why','Why each exercise','The reason for every choice, from your own answers.','Grouped list'],
 ['trial','Free trial','The price and the day you pay are visible before you tap.','Grouped list, pinned button']]],
['train','Train','The workout, one-handed','Everything you touch mid-set sits in the lower half, with 60-point buttons. The barbell shows the plates to load as the weight changes.',[
 ['home','Home','Your week is a bar. Each session adds a plate.','Large title, tab bar, detached coach button'],
 ['rest','Rest day','Says why rest matters and when you are ready.','Large title, tab bar'],
 ['plan','My plan','The week by day, with the coach’s reason.','Push screen, grouped list'],
 ['session','Session preview','Every exercise before you start.','Push screen, long-press menu'],
 ['live','Live set','Shows last time, and why today’s weight is what it is.','Haptic on log, video with captions'],
 ['timer','Rest timer','Counts down for real. Effort is asked here, when hands are free.','Live timer, haptic at zero'],
 ['swap','Swap','Free for everyone. One tap and you are back.','Bottom sheet (showCupertinoSheet, showModalBottomSheet)'],
 ['plates','Plate calculator','The same barbell, larger, with a list.','Bottom sheet'],
 ['endask','End workout','Sets are always saved.','System alert (CupertinoAlertDialog, AlertDialog)'],
 ['done','Workout done','Your total, your record, and next week’s weight.','Scroll view'],
 ['form1','Form check: set up','Camera permission is asked after this screen.','Camera permission in context'],
 ['form2','Form check: live','Rep count readable from two metres. One cue at a time.','Camera view, cue also spoken by VoiceOver'],
 ['form3','Form check: result','Your score on a plate, one tip, and the rep to look at.','Bar chart, grouped list'],
 ['adapt','Weekly update','Starts with the win, then what changed and why.','Grouped list']]],
['library','Library and coach','Find a move, ask a question','All 108 exercises are in the prototype. Tap any of them.',[
 ['library','Library','Browse by muscle, or search.','Search field, horizontal lists'],
 ['muscle','One muscle','A plain list scans faster than a grid.','Virtualised list'],
 ['filter','Filter','Starts from the equipment you own.','Bottom sheet, filter chips'],
 ['exercise','Exercise','Video, three or four cues, muscles.','Video with captions'],
 ['coach','Coach','A change to your plan is a card you accept or refuse.','Modal, message list']]],
['progress','Progress','Your results, and your friends','Progress now has its own tab. Friends moved to Profile, where they are quieter.',[
 ['you','Progress','Your main lift leads. The rest follows as lists.','Tab, line chart, grouped lists'],
 ['report','Monthly report','What went up, what needs work, and what changes next.','Scroll view, share sheet, PDF'],
 ['weight','Body weight','Private, in two taps.','Bottom sheet, stepper'],
 ['history','History','Every finished workout. Free shows four weeks.','Virtualised list'],
 ['recovery','Recovery','The title gives the answer.','Grouped list'],
 ['feedoff','Sharing off','Says exactly what friends would see.','Push screen, segmented control'],
 ['feed','Friends’ workouts','Three reactions, no comments.','Virtualised list, pull to refresh'],
 ['friends','Ranking','A plain list. No podium.','Grouped list'],
 ['invite','Invite','Two faces, one question. Opens from a friend’s link.','Universal link, app link'],
 ['addfriend','Add a friend','Invite link first, username second.','Bottom sheet, system share sheet']]],
['profile','Profile and Pro','Your details, settings and the subscription','Settings use the system’s own list style. Red is only for deleting.',[
 ['profile','Profile','Three facts and your year, then details.','Large header, grouped lists'],
 ['badges','Milestones','Each one is a plate. The rim fills as you get close.','Grid'],
 ['training','Training preferences','Each row reopens the same question as onboarding.','Modal, grouped list'],
 ['askregen','Rebuild plan','Never rebuilds without asking.','System alert'],
 ['settings','Settings','One place for language, units, privacy and account.','Grouped list, system switch (CupertinoSwitch, Switch)'],
 ['delacc','Delete account','Lists what goes, and offers an export first.','Pinned destructive button'],
 ['support','Help and support','Assistant first, then a person in the same chat.','Message list'],
 ['programs','Ready-made plans','Photo cards. The best fit for your week comes first.','Filter chips, card grid'],
 ['program','One plan','Facts, the week, then start.','Push screen'],
 ['paywall','Paywall','Shows your own form score, next week and progress.','Full-screen modal, short feature video, store purchase sheet'],
 ['sub','Subscription','When it ends, what it costs, how to cancel.','Grouped list']]],
['states','When things go wrong','Loading, empty, offline and limits','These are the screens people meet on a bad day.',[
 ['planfail','Plan failed','Answers are kept.','Empty state with retry'],
 ['loading','Loading','The page keeps its shape.','Skeleton'],
 ['feednone','No friends yet','One clear next step.','Empty state'],
 ['offline','Offline workout','Training never stops. Text cues replace the video.','Inline notice'],
 ['nothing','No results','Suggests what to try.','Empty state'],
 ['limit','Coach limit','Says when free questions return.','Bottom sheet']]]
];
const NAME={},ORDER=[];SEC.forEach(s=>s[4].forEach(([id,n])=>{NAME[id]=n;ORDER.push(id)}));
const $=q=>document.querySelector(q);
const phone=id=>`<div class="ph" inert><div class="app">${S[id]()}</div></div>`;

$('#trio').innerHTML=['days','home','done'].map(phone).join('');
$('#main').innerHTML=SEC.map(([k,,h,p,ids])=>`<section class="part" id="p-${k}"><h2>${h}</h2><p>${p}</p><div class="gal">${ids.map(([id,n,a,b])=>`<div class="cell">${phone(id)}<button class="shot" type="button" data-open="${id}" aria-label="Open ${n}"></button><h3>${n}</h3><p>${a}</p><p>${b}</p></div>`).join('')}</div></section>`).join('');
$('#jump').innerHTML=SEC.map(([k,t])=>`<a href="#p-${k}">${t}</a>`).join('')+'<a href="#p-confirm">To confirm</a>';
$('#count').textContent=ORDER.length;
/* gallery stills load lazily: the page holds hundreds of thumbnails */
document.querySelectorAll('#main img').forEach(m=>{m.loading='lazy';m.decoding='async'});

const links=[...document.querySelectorAll('#jump a')];
const spy=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting)links.forEach(a=>a.classList.toggle('on',a.hash==='#'+e.target.id))}),{rootMargin:'-20% 0px -70% 0px'});
document.querySelectorAll('.part').forEach(s=>spy.observe(s));

/* ---------- player ---------- */
const pl=$('#pl'),stage=$('#stage');let cur=null,hist=[],tick=0,last=null;
const calm=matchMedia('(prefers-reduced-motion: reduce)');
function fit(){const w=document.documentElement.clientWidth-32,h=document.documentElement.clientHeight-stage.previousElementSibling.offsetHeight-24,k=Math.min(1,w/393,h/852);stage.style.setProperty('--k',k)}
function redraw(tag){const sel='#stage .sheet .list,#stage .sheet,#stage .app>.scroll',tops=[...document.querySelectorAll(sel)].map(x=>x.scrollTop);const left=[...document.querySelectorAll('#stage .hs')].map(x=>x.scrollLeft);paint();document.querySelectorAll(sel).forEach((x,k)=>x.scrollTop=tops[k]||0);document.querySelectorAll('#stage .hs').forEach((x,k)=>x.scrollLeft=left[k]||0);const b=[...stage.querySelectorAll('[data-q]')].find(x=>x.dataset.q===tag);if(b){b.focus({preventScroll:true});b.classList.add('tapped')}}
function count(el){const n=+el.dataset.count,t0=performance.now(),f=t=>{const p=Math.min(1,(t-t0)/900);el.textContent=Math.round(n*(1-(1-p)**3)).toLocaleString('en');if(p<1&&el.isConnected)requestAnimationFrame(f)};requestAnimationFrame(f)}
function paint(anim){
  const [id,arg]=cur.split(':');clearInterval(tick);
  stage.innerHTML=`<div class="ph"><div class="app ${anim?'in':''}">${S[id](arg)}</div></div>`;
  if(!calm.matches)stage.querySelectorAll('img[data-vid]').forEach(m=>{const v=document.createElement('video');Object.assign(v,{muted:true,loop:true,playsInline:true,autoplay:true,poster:m.src,src:`vid/${m.dataset.vid}.mp4`});v.setAttribute('aria-label',m.alt||'Exercise video');v.style.cssText=m.style.cssText;if(!m.closest('[inert]'))m.replaceWith(v)});
  if(anim&&!calm.matches)stage.querySelectorAll('[data-count]').forEach(count);
  $('#plname').textContent=NAME[id]||'';$('#plback').disabled=!hist.length;
  try{history.replaceState(null,'','#s-'+id)}catch(e){}
  if(id==='timer')tick=setInterval(()=>{if(L.rest>0){L.rest--;clock()}else clearInterval(tick)},1000);
}
function clock(){const c=$('#stage #clock'),r=$('#stage #ring');if(!c)return;c.textContent=Math.floor(L.rest/60)+':'+String(L.rest%60).padStart(2,'0');r.setAttribute('stroke-dashoffset',2*Math.PI*138*(1-Math.min(1,L.rest/120)))}
function go(t){
  if(t==='back'){if(hist.length){cur=hist.pop();paint()}else go('home');return}
  if(!S[t.split(':')[0]])return;
  if(cur)hist.push(cur);cur=t;
  if(t==='home')Object.assign(L,{set:2,w:62.5,r:6,log:['62.5 × 6'],rest:84});
  paint(true);
}
function open(id){last=document.activeElement;hist=[];cur=null;pl.hidden=false;document.body.style.overflow='hidden';fit();go(id);$('#plclose').focus()}
function shut(){pl.hidden=true;clearInterval(tick);stage.innerHTML='';document.body.style.overflow='';try{history.replaceState(null,'',location.pathname+location.search)}catch(e){}if(last)last.focus()}
stage.addEventListener('click',e=>{
  const b=e.target.closest('button');if(!b)return;const d=b.dataset;
  if(d.q){act(d.q);if(d.to)go(d.to);else redraw(d.q);return}
  if(d.w){L.w=Math.max(20,Math.min(260,L.w+ +d.w));paint();return}
  if(d.r){L.r=Math.max(1,Math.min(30,L.r+ +d.r));paint();return}
  if(d.t){L.rest=Math.max(0,Math.min(300,L.rest+ +d.t));clock();return}
  if('log' in d){L.log.push(`${L.w} × ${L.r}`);L.set++;L.rest=120;go('timer');return}
  if(b.getAttribute('role')==='switch'){b.setAttribute('aria-checked',b.getAttribute('aria-checked')!=='true');return}
  if(b.hasAttribute('aria-pressed')){
    const one=b.closest('[data-one]'),max=b.closest('[data-max]'),on=b.getAttribute('aria-pressed')==='true';
    const set=(x,v)=>{x.setAttribute('aria-pressed',v);const m=x.classList.contains('opt')&&x.querySelector('.i');if(m)m.innerHTML=`&#x${IC[v?'ok':'ring']};`};
    if(one)one.querySelectorAll('[aria-pressed]').forEach(x=>set(x,x===b));
    else if(!on&&max&&max.querySelectorAll('[aria-pressed=true]').length>=+max.dataset.max)return;
    else set(b,!on);
  }
  if(d.to)go(d.to);
});
stage.addEventListener('scroll',e=>{const b=stage.querySelector('.sb.k');if(b&&e.target.matches('.app>.scroll'))b.classList.toggle('past',e.target.scrollTop>300)},true);
stage.addEventListener('input',e=>{const x=e.target;if(x.dataset.l){const [k,f]=x.dataset.l.split(':');Q.lifts[k][f]=x.value}
  if('find' in x.dataset){const v=x.value.trim().toLowerCase();stage.querySelectorAll('.sheet .list .li').forEach((b,k)=>{b.hidden=v?!b.textContent.toLowerCase().includes(v):k>=POP.length-Q.lifts.filter(l=>POP.includes(l.id)).length})}});
document.addEventListener('click',e=>{const o=e.target.closest('[data-open]');if(o)open(o.dataset.open)});
$('#plclose').onclick=shut;$('#plback').onclick=()=>go('back');
$('#plnext').onclick=()=>{const k=ORDER.indexOf(cur.split(':')[0]);go(ORDER[(k+1)%ORDER.length])};
document.querySelectorAll('[data-modebtn]').forEach(b=>b.onclick=()=>{const l=document.documentElement.dataset.mode!=='light';document.documentElement.dataset.mode=l?'light':'dark';document.querySelectorAll('[data-modebtn]').forEach(x=>x.textContent=l?'Show dark':'Show light')});
document.querySelectorAll('[data-textbtn]').forEach(b=>b.onclick=()=>{const on=document.documentElement.dataset.text!=='large';document.documentElement.dataset.text=on?'large':'';document.querySelectorAll('[data-textbtn]').forEach(x=>{x.setAttribute('aria-pressed',on);x.textContent=on?'Normal text':'Larger text'})});
document.addEventListener('keydown',e=>{if(pl.hidden)return;if(e.key==='Escape')shut()});
addEventListener('resize',()=>{if(!pl.hidden)fit()});
const route=()=>{const m=/^#s-(\w+)$/.exec(location.hash);if(m&&S[m[1]]&&(pl.hidden||cur!==m[1]))open(m[1])};
addEventListener('hashchange',route);route();
