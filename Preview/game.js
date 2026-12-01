import * as THREE from './vendor/three.module.js';

const $ = id => document.getElementById(id);
const clamp = THREE.MathUtils.clamp;
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
const scene = new THREE.Scene();
scene.background = new THREE.Color('#d1e0e6');
scene.fog = new THREE.Fog('#d1e0e6', 65, 125);
const camera = new THREE.OrthographicCamera(-30, 30, 20, -20, .1, 180);
let renderer;
try {
  renderer = new THREE.WebGLRenderer({antialias:true, alpha:false, powerPreference:'high-performance'});
} catch (error) {
  $('error').classList.remove('hidden');
  $('error').textContent = '此浏览器暂时无法启动 3D 雪林。请使用支持 WebGL 2 的 Safari、Chrome 或 Edge 打开本地预览。';
  throw error;
}
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.6));
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFShadowMap;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.0;
$('scene').appendChild(renderer.domElement);

scene.add(new THREE.HemisphereLight('#f4fbff', '#78908a', 1.75));
const sun = new THREE.DirectionalLight('#fff0d3', 3.0);
sun.position.set(-13, 28, 14);
sun.castShadow = true;
sun.shadow.mapSize.set(2048,2048);
sun.shadow.camera.left = sun.shadow.camera.bottom = -24;
sun.shadow.camera.right = sun.shadow.camera.top = 24;
sun.shadow.camera.near = .5;
sun.shadow.camera.far = 70;
sun.shadow.bias = -.0006;
sun.shadow.normalBias = .035;
scene.add(sun);
const rimLight = new THREE.DirectionalLight('#b4e6ff', .9);
rimLight.position.set(12,12,-18); scene.add(rimLight);

const material = (color, extra={}) => new THREE.MeshStandardMaterial({color, roughness:.88, metalness:0, ...extra});
const mats = {
  snow: material('#f5f8f2'), powder:material('#e2edf0'), ice:material('#a4bfc8'), deepIce:material('#759aa3'),
  pine:material('#315c51'), pineLight:material('#4d7964'), bark:material('#7a6652'), gold:material('#bda065',{metalness:.3,roughness:.5}),
  red:material('#ae7166'), sage:material('#799d85'), ribbon:material('#e6cf97'), wood:material('#b48e65'), roof:material('#47675a'),
  window:material('#ffd989',{emissive:'#ffbf59',emissiveIntensity:1.4}), trail:material('#c5d7dd'),
};
const ballGeometry = new THREE.SphereGeometry(1, 24, 18);
const snowPuffGeometry = new THREE.SphereGeometry(1, 12, 8);
const objectRoot = new THREE.Group();scene.add(objectRoot);
const trees = [], gifts = [], particles = [], tracks = [];
let randomSeed = 19841;
function rand(){ randomSeed=(randomSeed*1664525+1013904223)>>>0;return randomSeed/4294967296; }
function mesh(geometry,mat,x=0,y=0,z=0,parent=objectRoot,shadow=true){
  const m=new THREE.Mesh(geometry,mat);m.position.set(x,y,z);m.castShadow=shadow;m.receiveShadow=true;parent.add(m);return m;
}
function sphere(mat,x,y,z,sx,sy=sx,sz=sx,parent=objectRoot,shadow=true){
  const m=mesh(snowPuffGeometry,mat,x,y,z,parent,shadow);m.scale.set(sx,sy,sz);return m;
}

// The whole snowfield is a small, tactile diorama. Every asset is generated locally.
mesh(new THREE.CylinderGeometry(19,18.7,.9,96), mats.deepIce,0,-.63,0);
mesh(new THREE.CylinderGeometry(19.12,19.0,.5,96), mats.ice,0,-.18,0);
mesh(new THREE.CylinderGeometry(19.25,19.14,.35,96), mats.snow,0,.04,0);
const terrain = mesh(new THREE.CircleGeometry(19.2,96), mats.snow,0,.225,0);
terrain.rotation.x=-Math.PI/2;
for(let i=0;i<30;i++){
  const a=i/30*Math.PI*2, r=18.5+rand()*.4;
  sphere(mats.powder,Math.sin(a)*r,.25,Math.cos(a)*r,.7+rand()*.6,.25,.7+rand()*.6,objectRoot,false);
}
for(let i=0;i<23;i++){
  const a=rand()*Math.PI*2,r=14+rand()*3;
  sphere(mats.snow,Math.sin(a)*r,.31,Math.cos(a)*r,.6+rand(),.16,.5+rand(),objectRoot,false);
}

function makeTree(x,z,scale=1,type='snow'){
  const group=new THREE.Group();group.position.set(x,.22,z);objectRoot.add(group);
  mesh(new THREE.CylinderGeometry(.18,.25,1.6,9),mats.bark,0,.8,0,group);
  const layers=[{y:1.4,r:1.25,h:1.9},{y:2.35,r:1.0,h:1.7},{y:3.15,r:.68,h:1.5}];
  for(const {y,r,h} of layers){
    const foliage=mesh(new THREE.ConeGeometry(r,h,14),type==='secret'?mats.pineLight:mats.pine,0,y,0,group);
    foliage.rotation.y=.2;
    const snow=mesh(new THREE.ConeGeometry(r*.91,h*.73,14),mats.snow,0,y+h*.18,0,group);
    snow.rotation.y=.2;
  }
  if(type==='gift'){
    for(let j=0;j<6;j++){
      const a=j/6*Math.PI*2;
      sphere(j%2?mats.ribbon:mats.red,Math.sin(a)*.85,1.85+Math.sin(a*2)*.2,Math.cos(a)*.85,.12,.13,.12,group,false);
    }
    const ribbon=mesh(new THREE.TorusGeometry(.24,.045,5,12),mats.ribbon,0,3.87,0,group);ribbon.rotation.x=Math.PI/2;
  }
  if(type==='secret'){
    const ring=mesh(new THREE.TorusGeometry(.4,.055,7,24),mats.gold,0,4.13,0,group);ring.rotation.x=Math.PI/2;
    sphere(mats.window,0,4.35,0,.15,.22,.15,group,false);
    for(let j=0;j<9;j++){
      const a=j/9*Math.PI*2;
      sphere(mats.window,Math.sin(a)*.87,2.35+j*.055,Math.cos(a)*.87,.05,.05,.05,group,false);
    }
  }
  group.scale.setScalar(scale);
  const t={x,z,group,type,radius:.48*scale,cooldown:0,wobble:0,hits:0,dropped:false,scale};trees.push(t);return t;
}

const giftTrees = [makeTree(-3,1,1.06,'gift'),makeTree(5,-4,.94,'gift'),makeTree(-7,-7,1,'gift')];
const secretTree = makeTree(6.5,-11,1.17,'secret');
const treePositions=[[-12,5,1.2],[-11,-1,.88],[-14,-6,1],[-9,10,.9],[-5,13,1.1],[1,14,.8],[7,12,1.1],[12,8,.95],[14,2,1.1],[12,-5,.9],[10,-11,.87],[2,-15,.9],[-4,-14,1.1],[-10,-11,.86],[-15,1,.78],[-14,9,.8],[1,-7,.68],[10,1,.76],[-7,4,.7],[2,4,.66],[9,5,.65],[-3,-10,.65],[15,-3,.7]];
treePositions.forEach(p=>makeTree(...p));

function makeGift(x,z,index){
  const group=new THREE.Group();group.position.set(x,.7,z);objectRoot.add(group);
  mesh(new THREE.BoxGeometry(.68,.62,.68),index===1?mats.sage:mats.red,0,0,0,group);
  mesh(new THREE.BoxGeometry(.13,.65,.7),mats.ribbon,0,0,0,group);
  mesh(new THREE.BoxGeometry(.7,.65,.13),mats.ribbon,0,0,0,group);
  const loop=mesh(new THREE.TorusGeometry(.12,.035,5,12),mats.ribbon,-.1,.37,0,group);loop.rotation.y=.4;
  const loop2=loop.clone();loop2.position.x=.1;loop2.rotation.y=-.4;group.add(loop2);
  const gift={group,x,z,collected:false,index,age:0};gifts.push(gift);return gift;
}

const cabin = new THREE.Group();cabin.position.set(9,.23,-14);cabin.rotation.y=-.3;cabin.visible=false;objectRoot.add(cabin);
mesh(new THREE.BoxGeometry(3.4,2.6,2.6),mats.wood,0,1.3,0,cabin);
const roof=mesh(new THREE.CylinderGeometry(0,2.7,1.7,4),mats.roof,0,3.25,0,cabin);roof.rotation.y=Math.PI/4;roof.scale.z=.82;
const roofSnow=mesh(new THREE.CylinderGeometry(0,2.65,1.55,4),mats.snow,0,3.48,0,cabin);roofSnow.rotation.y=Math.PI/4;roofSnow.scale.z=.82;
mesh(new THREE.BoxGeometry(.62,1.35,.12),mats.bark,0,.72,1.35,cabin);
mesh(new THREE.BoxGeometry(.75,.8,.12),mats.window,-1,1.5,1.35,cabin);
mesh(new THREE.BoxGeometry(.75,.8,.12),mats.window,1,1.5,1.35,cabin);
mesh(new THREE.BoxGeometry(.06,.82,.14),mats.wood,-1,1.5,1.36,cabin);
mesh(new THREE.BoxGeometry(.77,.06,.14),mats.wood,-1,1.5,1.36,cabin);
mesh(new THREE.BoxGeometry(.06,.82,.14),mats.wood,1,1.5,1.36,cabin);
mesh(new THREE.BoxGeometry(.77,.06,.14),mats.wood,1,1.5,1.36,cabin);
mesh(new THREE.BoxGeometry(.55,1.6,.6),mats.bark,1.05,3.7,-.6,cabin);
sphere(mats.snow,1.05,4.55,-.6,.44,.12,.44,cabin);
const cabinLight=new THREE.PointLight('#ffd086',5,9,2);cabinLight.position.set(0,1.5,2);cabin.add(cabinLight);
for(let i=0;i<5;i++){
  const post=mesh(new THREE.CylinderGeometry(.05,.07,.6,6),mats.bark,-2+i, .3,2.4,cabin);
  sphere(mats.snow,post.position.x,.65,2.4,.16,.1,.16,cabin);
}

// A frozen pond and small timber sign give the world landmarks beyond its quests.
const pond=mesh(new THREE.CircleGeometry(2.7,48),material('#a9cbd3',{roughness:.24,metalness:.12}),-8,.237,9);
pond.rotation.x=-Math.PI/2;pond.scale.y=.68;
for(let i=0;i<7;i++){
  const x=-10.5+i*.75;
  mesh(new THREE.BoxGeometry(.7,.1,.8),mats.wood,x,.35,11.5);
}
const sign=new THREE.Group();sign.position.set(1,.25,9.5);sign.rotation.y=.2;objectRoot.add(sign);
mesh(new THREE.CylinderGeometry(.06,.07,1.3,7),mats.bark,0,.65,0,sign);
mesh(new THREE.BoxGeometry(.95,.48,.1),mats.wood,0,1.2,0,sign);
sphere(mats.snow,0,1.5,0,.55,.09,.13,sign);
const arrow=mesh(new THREE.ConeGeometry(.12,.32,3),mats.ribbon,.08,1.2,.07,sign);arrow.rotation.z=-Math.PI/2;

// Small warm landmarks sit beside the open routes, without blocking a roll.
function makeLantern(x,z){
  const group=new THREE.Group();group.position.set(x,.25,z);objectRoot.add(group);
  mesh(new THREE.CylinderGeometry(.055,.09,2.05,8),mats.bark,0,1.02,0,group);
  mesh(new THREE.CylinderGeometry(.24,.2,.1,8),mats.gold,0,2.08,0,group);
  mesh(new THREE.CylinderGeometry(.18,.18,.43,8),mats.window,0,2.34,0,group,false);
  mesh(new THREE.ConeGeometry(.34,.24,8),mats.roof,0,2.66,0,group);
  sphere(mats.snow,0,2.78,0,.29,.09,.29,group,false);
  const light=new THREE.PointLight('#ffd493',2.2,5,2);light.position.set(0,2.15,0);group.add(light);
}
[[-2.3,8.8],[4.1,8.2],[-11.3,6.2],[11,-7.5]].forEach(([x,z])=>makeLantern(x,z));
const snowman=new THREE.Group();snowman.position.set(-5.0,.25,7.5);snowman.rotation.y=.65;objectRoot.add(snowman);
sphere(mats.snow,0,.55,0,.57,.58,.55,snowman);
sphere(mats.snow,0,1.32,0,.39,.4,.38,snowman);
sphere(mats.bark,-.12,1.42,.32,.035,.04,.035,snowman,false);
sphere(mats.bark,.12,1.42,.32,.035,.04,.035,snowman,false);
const carrot=mesh(new THREE.ConeGeometry(.055,.27,7),mats.red,0,1.3,.45,snowman);carrot.rotation.x=Math.PI/2;
mesh(new THREE.CylinderGeometry(.36,.36,.07,14),mats.pine,0,1.73,0,snowman);
mesh(new THREE.CylinderGeometry(.23,.24,.35,14),mats.pine,0,1.94,0,snowman);
const snowmanScarf=mesh(new THREE.TorusGeometry(.31,.07,6,20),mats.red,0,1.04,0,snowman);snowmanScarf.rotation.x=Math.PI/2;
mesh(new THREE.BoxGeometry(.13,.39,.06),mats.red,.18,.82,.34,snowman);

const ballGroup=new THREE.Group();scene.add(ballGroup);
const ball = mesh(ballGeometry,mats.snow,0,0,0,ballGroup);ball.castShadow=true;
for(let i=0;i<10;i++){
  const a=rand()*Math.PI*2,b=Math.acos(rand()*2-1);
  sphere(mats.powder,Math.sin(b)*Math.cos(a)*.985,Math.cos(b)*.985,Math.sin(b)*Math.sin(a)*.985,.085,.045,.08,ball);
}
const scarf=mesh(new THREE.TorusGeometry(.95,.045,6,40),mats.gold,0,0,0,ball);scarf.rotation.x=.34;
const ballShadow=mesh(new THREE.CircleGeometry(1,32),new THREE.MeshBasicMaterial({color:'#719494',transparent:true,opacity:.15,depthWrite:false}),0,.244,0,scene,false);ballShadow.rotation.x=-Math.PI/2;

const fairy=new THREE.Group();scene.add(fairy);
sphere(mats.window,0,0,0,.11,.11,.11,fairy,false);
const fairyHalo=mesh(new THREE.SphereGeometry(.25,12,8),new THREE.MeshBasicMaterial({color:'#f7d788',transparent:true,opacity:.15,depthWrite:false}),0,0,0,fairy,false);
fairy.visible=false;

const snowCount=reducedMotion?70:230;
const snowPositions=new Float32Array(snowCount*3);
const snowVelocities=[];
for(let i=0;i<snowCount;i++){snowPositions[i*3]=(rand()-.5)*60;snowPositions[i*3+1]=rand()*20;snowPositions[i*3+2]=(rand()-.5)*60;snowVelocities.push(.18+rand()*.25)}
const snowGeo=new THREE.BufferGeometry();snowGeo.setAttribute('position',new THREE.BufferAttribute(snowPositions,3));
const snowfall=new THREE.Points(snowGeo,new THREE.PointsMaterial({color:'#ffffff',size:.055,transparent:true,opacity:.7,sizeAttenuation:true,depthWrite:false}));scene.add(snowfall);

let state={started:false,paused:false,completed:false,gifts:0,secretHits:0,secretUnlocked:false,guide:false};
let px=0,pz=6.7,vx=0,vz=0,radius=.7,distance=0,clock=0,toastUntil=0,lastTrackX=0,lastTrackZ=6.7,guideRetreat=0,retreatX=0,retreatZ=0;
let joystickX=0,joystickY=0,braking=false,joystickPointer=null,brakePointer=null;
const keys=new Set();
const desired=new THREE.Vector2();
const camBase=new THREE.Vector3(27,32,36), camTarget=new THREE.Vector3();

Object.defineProperty(window,'snowglobeState',{get:()=>Object.freeze({...state,x:px,z:pz,vx,vz,radius,speed:Math.hypot(vx,vz),treeCount:trees.length,giftsOnMap:gifts.filter(g=>!g.collected).length})});

function toast(text,seconds=4){$('toast-text').textContent=text;toastUntil=clock+seconds;$('toast').classList.add('visible')}
function updateHUD(){
  // Observation only: gameplay never reads these DOM values as input.
  Object.assign($('scene').dataset,{
    x:px.toFixed(3),z:pz.toFixed(3),speed:Math.hypot(vx,vz).toFixed(3),
    paused:String(state.paused),started:String(state.started),gifts:String(state.gifts),
    secretHits:String(state.secretHits),completed:String(state.completed),radius:radius.toFixed(3)
  });
  $('gift-count').textContent=`${state.gifts} / 3`;
  $('secret-count').textContent=`${state.secretHits} / 3`;
  $('size-label').textContent=`雪球 ${Math.round(radius*100)} cm`;
  $('guide-label').textContent=state.guide?'萤火正带你寻找惊喜':'追随萤火，寻找彩蛋';
  $('guide').classList.toggle('active',state.guide);
  $('chapter').textContent=state.secretUnlocked?'02 / 灯火':'01 / 初雪';
  $('motion-label').textContent=!state.started?'等待漫游':state.paused?'休息片刻':state.guide?'跟着萤火走':braking?'慢一点，也很好':'在雪林漫游';
}
function resetGame(){
  state={started:true,paused:false,completed:false,gifts:0,secretHits:0,secretUnlocked:false,guide:false};
  px=0;pz=6.7;vx=vz=0;radius=.7;distance=0;guideRetreat=0;lastTrackX=0;lastTrackZ=pz;
  keys.clear();releaseJoystick();braking=false;
  for(const t of trees){t.cooldown=0;t.wobble=0;t.hits=0;t.dropped=false;t.group.rotation.set(0,0,0)}
  for(const g of gifts){
    objectRoot.remove(g.group);
    const geometries=new Set();g.group.traverse(node=>{if(node.geometry)geometries.add(node.geometry)});
    for(const geometry of geometries)geometry.dispose();
  }gifts.length=0;
  for(const p of particles){scene.remove(p.mesh);p.mesh.geometry.dispose()}particles.length=0;
  for(const t of tracks){scene.remove(t);t.geometry.dispose()}tracks.length=0;
  cabin.visible=false;$('intro').classList.add('dismissed');$('pause-overlay').classList.add('hidden');$('finish-overlay').classList.add('hidden');
  $('pause').textContent='Ⅱ';$('pause').setAttribute('aria-label','暂停游戏');
  updateHUD();toast('先找挂彩带的树，撞一撞会有惊喜。',6);
}
function startGame(){if(!state.started){resetGame();return}setPaused(false)}
function setPaused(paused){
  if(!state.started)return;
  state.paused=paused;keys.clear();releaseJoystick();braking=false;vx=vz=0;
  $('pause-overlay').classList.toggle('hidden',!paused);$('pause').textContent=paused?'▷':'Ⅱ';$('pause').setAttribute('aria-label',paused?'继续游戏':'暂停游戏');updateHUD();
}
function finish(){
  if(state.completed)return;state.completed=true;state.guide=false;vx=vz=0;
  burst(cabin.position.x,2,cabin.position.z,36,true);$('finish-overlay').classList.remove('hidden');
  updateHUD();toast('灯亮了。这里就是你的冬日小屋。',8);
}
$('start').addEventListener('click',startGame);
$('pause').addEventListener('click',()=>{if(!state.started)startGame();else setPaused(!state.paused)});
$('resume').addEventListener('click',()=>setPaused(false));
$('reset').addEventListener('click',resetGame);$('again').addEventListener('click',resetGame);
$('continue').addEventListener('click',()=>{$('finish-overlay').classList.add('hidden')});
$('guide').addEventListener('click',()=>{
  if(!state.started)startGame();if(state.paused)setPaused(false);
  state.guide=!state.guide;guideRetreat=0;updateHUD();
  toast(state.guide?'跟着金色萤火，它会帮你找到树里的秘密。':'换你来带路。方向键或拖动圆盘控制雪球。',5);
});
window.addEventListener('keydown',e=>{
  if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight',' ','w','a','s','d','W','A','S','D'].includes(e.key)){
    e.preventDefault();if(!state.started)startGame();
    keys.add(e.key.toLowerCase());if(e.key===' ')braking=true;
    if(state.guide&&e.key!==' '){state.guide=false;updateHUD()}
  }
  if(e.key==='Escape'&&state.started)setPaused(!state.paused);
});
window.addEventListener('keyup',e=>{keys.delete(e.key.toLowerCase());if(e.key===' ')braking=false});
window.addEventListener('blur',()=>{keys.clear();braking=false;releaseJoystick();if(state.started&&!state.paused)setPaused(true)});
document.addEventListener('visibilitychange',()=>{if(document.hidden&&state.started)setPaused(true)});

function moveJoystick(e){
  if(e.pointerId!==joystickPointer)return;
  const bounds=$('joystick').getBoundingClientRect(),max=bounds.width*.31;
  let x=e.clientX-(bounds.left+bounds.width/2),y=e.clientY-(bounds.top+bounds.height/2);
  const length=Math.hypot(x,y);if(length>max){x*=max/length;y*=max/length}
  joystickX=x/max;joystickY=-y/max;$('joystick-knob').style.transform=`translate(${x}px,${y}px)`;
}
function releaseJoystick(){joystickPointer=null;joystickX=joystickY=0;$('joystick-knob').style.transform='translate(0,0)'}
$('joystick').addEventListener('pointerdown',e=>{if(!state.started)startGame();if(state.paused)return;joystickPointer=e.pointerId;$('joystick').setPointerCapture(e.pointerId);state.guide=false;updateHUD();moveJoystick(e)});
$('joystick').addEventListener('pointermove',moveJoystick);
$('joystick').addEventListener('pointerup',releaseJoystick);$('joystick').addEventListener('pointercancel',releaseJoystick);
$('brake').addEventListener('pointerdown',e=>{brakePointer=e.pointerId;$('brake').setPointerCapture(e.pointerId);braking=true;$('brake').classList.add('held');updateHUD()});
function releaseBrake(){brakePointer=null;braking=false;$('brake').classList.remove('held');updateHUD()}
$('brake').addEventListener('pointerup',releaseBrake);$('brake').addEventListener('pointercancel',releaseBrake);

function burst(x,y,z,count=16,golden=false){
  for(let i=0;i<count;i++){
    const size=.055+rand()*.11;
    const p=mesh(new THREE.SphereGeometry(size,6,4),golden?mats.ribbon:mats.snow,x+(rand()-.5),y+rand(),z+(rand()-.5),scene,false);
    particles.push({mesh:p,vx:(rand()-.5)*4,vy:2+rand()*3,vz:(rand()-.5)*4,life:1.2+rand()*.6});
  }
}
function collide(t,nx,nz,speed){
  if(t.cooldown>0||speed<.38)return;
  t.cooldown=1.3;t.wobble=.23;t.hits++;
  burst(t.x,2*t.scale,t.z,15,t.type==='secret');
  if(t.type==='gift'&&!t.dropped){
    t.dropped=true;
    // Drop on the approaching side so the gift is visible and immediately reachable.
    makeGift(t.x+nx*2.6,t.z+nz*2.6,giftTrees.indexOf(t));
    toast('礼物掉下来啦！滚过去，把它带走。',4.2);
  }else if(t.type==='secret'&&!state.secretUnlocked){
    state.secretHits=Math.min(3,state.secretHits+1);
    toast(state.secretHits===1?'老树轻轻响了一声。再来两下？':state.secretHits===2?'树冠亮起来了！还有一下。':'秘密之门打开了，雪林深处亮起了灯。',5);
    if(state.secretHits===3){
      state.secretUnlocked=true;cabin.visible=true;cabin.scale.setScalar(.05);burst(t.x,3,t.z,32,true);
    }
    updateHUD();
  }else if(t.type==='snow'&&t.hits===1){toast('扑簌——落了你一头雪。',2.8)}
  if(state.guide&&t.type==='secret'&&!state.secretUnlocked){guideRetreat=1.3;retreatX=nx;retreatZ=nz}
}
function getObjective(){
  const loose=gifts.filter(g=>!g.collected);
  if(loose.length)return {x:loose[0].x,z:loose[0].z,kind:'gift'};
  const t=giftTrees.find(t=>!t.dropped);
  if(t)return {x:t.x,z:t.z,kind:'tree',tree:t};
  if(!state.secretUnlocked)return {x:secretTree.x,z:secretTree.z,kind:'tree',tree:secretTree};
  if(!state.completed)return {x:8.8,z:-10.9,kind:'home'};
  return null;
}
function guideInput(dt){
  const target=getObjective();if(!target){state.guide=false;updateHUD();return new THREE.Vector2()}
  fairy.visible=true;fairy.position.set(target.x,2.0+Math.sin(clock*2)*.2,target.z);
  if(guideRetreat>0){guideRetreat-=dt;return new THREE.Vector2(retreatX,retreatZ)}
  let dx=target.x-px,dz=target.z-pz,len=Math.hypot(dx,dz)||1;dx/=len;dz/=len;
  // Local obstacle steering preserves real motion and collisions while making exploration accessible.
  let ax=0,az=0;
  for(const t of trees){
    if(t===target.tree)continue;
    const ox=px-t.x,oz=pz-t.z,d=Math.hypot(ox,oz);
    if(d<2.6&&d>.01){const power=(2.6-d)/2.6*2.8;ax+=ox/d*power;az+=oz/d*power}
  }
  const out=new THREE.Vector2(dx+ax,dz+az);if(out.length()>1)out.normalize();
  if(target.kind==='gift'&&len<2.3)out.multiplyScalar(.5+len*.17);
  return out;
}
function addTrack(){
  const track=mesh(new THREE.CircleGeometry(radius*.72,12),mats.trail,px,.24,pz,scene,false);track.rotation.x=-Math.PI/2;track.scale.y=.7;
  tracks.push(track);if(tracks.length>420){const old=tracks.shift();scene.remove(old);old.geometry.dispose()}
  lastTrackX=px;lastTrackZ=pz;
}
function physics(dt){
  if(!state.started||state.paused||!$('finish-overlay').classList.contains('hidden'))return;
  let input;
  if(state.guide)input=guideInput(dt);
  else {
    fairy.visible=false;
    let ix=joystickX+((keys.has('arrowright')||keys.has('d'))?1:0)-((keys.has('arrowleft')||keys.has('a'))?1:0);
    let iy=joystickY+((keys.has('arrowup')||keys.has('w'))?1:0)-((keys.has('arrowdown')||keys.has('s'))?1:0);
    desired.set(ix,iy);if(desired.length()>1)desired.normalize();
    input=new THREE.Vector2(desired.x*.8-desired.y*.6,-desired.x*.6-desired.y*.8);
  }
  const brakingNow=braking||keys.has(' ');
  const damping=Math.exp(-(brakingNow?11:1.7)*dt);
  vx=(vx+input.x*7.5*dt)*damping;vz=(vz+input.y*7.5*dt)*damping;
  const speed=Math.hypot(vx,vz);if(speed>4){vx*=4/speed;vz*=4/speed}
  const oldX=px,oldZ=pz;px+=vx*dt;pz+=vz*dt;
  for(const t of trees){
    const dx=px-t.x,dz=pz-t.z,d=Math.hypot(dx,dz),min=radius+t.radius;
    if(d<min){
      const nx=d>.001?dx/d:1,nz=d>.001?dz/d:0;
      collide(t,nx,nz,Math.hypot(vx,vz));
      px=t.x+nx*min;pz=t.z+nz*min;
      const dot=vx*nx+vz*nz;if(dot<0){vx-=dot*nx*1.55;vz-=dot*nz*1.55}
    }
  }
  const edge=18.35-radius,d=Math.hypot(px,pz);
  if(d>edge){const nx=px/d,nz=pz/d;px=nx*edge;pz=nz*edge;const dot=vx*nx+vz*nz;if(dot>0){vx-=dot*nx*1.4;vz-=dot*nz*1.4}}
  const travelled=Math.hypot(px-oldX,pz-oldZ);distance+=travelled;radius=Math.min(1.05,.7+distance*.0009);
  ball.rotation.z-= (px-oldX)/radius;ball.rotation.x+=(pz-oldZ)/radius;
  if(Math.hypot(px-lastTrackX,pz-lastTrackZ)>radius*.7)addTrack();
  for(const gift of gifts){
    if(!gift.collected&&Math.hypot(px-gift.x,pz-gift.z)<radius+.65){
      gift.collected=true;gift.group.visible=false;state.gifts++;burst(gift.x,1,gift.z,24,true);
      toast(state.gifts===3?'三份礼物都找到了！去敲一敲金色的老树。':`收好第 ${state.gifts} 份礼物，冬天还藏着更多惊喜。`,4.5);updateHUD();
    }
  }
  if(state.secretUnlocked&&state.gifts===3&&Math.hypot(px-8.8,pz+10.9)<2)finish();
}

function resize(){
  const w=innerWidth,h=innerHeight,aspect=w/h;
  const height=aspect<.85?46/aspect:39;
  camera.left=-height*aspect/2;camera.right=height*aspect/2;camera.top=height/2;camera.bottom=-height/2;camera.updateProjectionMatrix();
  renderer.setSize(w,h);
}
window.addEventListener('resize',resize);resize();updateHUD();
let previous=performance.now(),hudTick=0;
function frame(now){
  requestAnimationFrame(frame);
  const dt=Math.min((now-previous)/1000,.045);previous=now;clock+=dt;
  physics(dt);
  for(const t of trees){t.cooldown=Math.max(0,t.cooldown-dt);t.wobble=Math.max(0,t.wobble-dt*.45);t.group.rotation.z=Math.sin(clock*22)*t.wobble;t.group.rotation.x=Math.cos(clock*19)*t.wobble*.4}
  for(const gift of gifts){if(!gift.collected){gift.age+=dt;gift.group.position.y=.9+Math.sin(gift.age*2.5)*.12;gift.group.rotation.y+=dt*.35}}
  for(let i=particles.length-1;i>=0;i--){const p=particles[i];p.life-=dt;p.vy-=5*dt;p.mesh.position.x+=p.vx*dt;p.mesh.position.y+=p.vy*dt;p.mesh.position.z+=p.vz*dt;p.mesh.scale.setScalar(Math.max(0,Math.min(1,p.life*2)));if(p.life<=0||p.mesh.position.y<.24){scene.remove(p.mesh);p.mesh.geometry.dispose();particles.splice(i,1)}}
  if(state.secretUnlocked&&cabin.scale.x<1)cabin.scale.lerp(new THREE.Vector3(1,1,1),Math.min(1,dt*3));
  ballGroup.position.set(px,.24+radius,pz);ball.scale.setScalar(radius);
  ballShadow.position.set(px,.245,pz);ballShadow.scale.setScalar(radius*1.25);
  const introVisible=!state.started;
  const portrait=innerWidth/innerHeight<.85;
  const offset=introVisible?new THREE.Vector3(portrait?0:-6,0,portrait?0:4.5):new THREE.Vector3(px,0,pz);
  camTarget.lerp(offset,reducedMotion?1:Math.min(1,dt*2.2));
  camera.position.copy(camBase).add(camTarget);camera.lookAt(camTarget);
  const targetZoom=introVisible?1:(portrait?1.5:1.7);
  camera.zoom=THREE.MathUtils.lerp(camera.zoom,targetZoom,reducedMotion?1:Math.min(1,dt*1.35));
  camera.updateProjectionMatrix();
  const positions=snowGeo.attributes.position.array;
  if(!state.paused){for(let i=0;i<snowCount;i++){positions[i*3]+=(reducedMotion?0:.08)*dt;positions[i*3+1]-=snowVelocities[i]*dt;if(positions[i*3+1]<.3)positions[i*3+1]=20}snowGeo.attributes.position.needsUpdate=true}
  fairyHalo.scale.setScalar(1+Math.sin(clock*4)*.15);
  if(clock>toastUntil)$('toast').classList.remove('visible');
  hudTick+=dt;if(hudTick>.2){hudTick=0;updateHUD()}
  renderer.render(scene,camera);
}
requestAnimationFrame(frame);
