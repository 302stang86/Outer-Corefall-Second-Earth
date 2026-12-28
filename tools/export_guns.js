// The Handgun, Pump Shotgun, Pulse Pistol and Combat Knife are painted instead: tools/gun_paint (dump.js, then paint.py).
// Exports the Equipment Studio firearms for the game with their moving parts as separate nodes (Body, Slide, Pump, Bolt, Mag, Shell).
const { chromium } = require('/opt/npm-tools/node_modules/playwright');
const http=require('http'),fs=require('fs'),path=require('path'),root='/home/claude/cbeq',out=process.argv[2];
const srv=http.createServer((q,r)=>{let p=path.join(root,decodeURIComponent(q.url.split('?')[0]));if(p.endsWith('/'))p+='index.html';fs.readFile(p,(e,d)=>{if(e){r.statusCode=404;return r.end()}r.setHeader('content-type',{'.js':'text/javascript','.html':'text/html','.css':'text/css'}[path.extname(p)]||'application/octet-stream');r.end(d)})}).listen(8778);
(async()=>{const b=await chromium.launch({executablePath:'/usr/bin/google-chrome',args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const pg=await b.newPage();pg.on('pageerror',e=>console.log('PAGE',e.message));
await pg.goto('http://localhost:8778/');await pg.waitForFunction(()=>typeof meshes!=='undefined'&&meshes.length>0,null,{timeout:90000});
for(const [g,name,furn] of [['carbine','carbine_rifle','#7f8862'],['scoped','scoped_rifle','#7f5739']]){
const r=await pg.evaluate(async([g,name,furn])=>{
 const rule={pistol:(t,a,c)=>a[1]>=.0435&&c[1]>.05?'Slide':t==='dark'&&c[1]<-.06?'Mag':'Body',
  shotgun:(t,a,c,z)=>(t==='furn'&&a[2]>.24)||(t==='steel'&&a[2]>.17&&z[2]<.26)?'Pump':'Body',
  carbine:(t,a,c,z)=>(t==='poly'||t==='dark')&&z[1]<=.0365&&a[2]>.07&&z[2]<.18?'Mag':'Body',
  scoped:(t,a,c,z)=>t==='dark'&&z[1]<=.0365&&a[2]>.08&&z[2]<.17?'Mag':(t==='steel'&&z[2]<-.049&&a[1]>.08&&z[1]<.11&&a[2]>-.09)||(t==='steel'&&a[0]<-.05&&z[2]<.02)||(t==='dark'&&z[0]<-.045&&a[2]>-.03&&z[2]<.03)?'Bolt':'Body'}[g];
 const B={},put=(node,surf,tag,pos,nor)=>{((B[node]??={})[surf]??=[]).push({tag,pos,nor})};
 for(const [surf,list] of Object.entries(Firearm.parts(g)))for(const p of list){const a=[9,9,9],z=[-9,-9,-9];for(let i=0;i<p.pos.length;i++){a[i%3]=Math.min(a[i%3],p.pos[i]);z[i%3]=Math.max(z[i%3],p.pos[i])}
  put(rule(p.tag,a,a.map((v,i)=>(v+z[i])/2),z),surf,p.tag,p.pos,p.normal)}
 const extra=(node,surf,tag,geo)=>{const q=geo.index?geo.toNonIndexed():geo;put(node,surf,tag,q.attributes.position.array,q.attributes.normal.array)};
 if(g==='pistol'){const m=new THREE.BoxGeometry(.0195,.100,.030);m.rotateX(.19);m.translate(0,-.014,-.0145);extra('Mag','metal','metal',m)}
 if(g==='shotgun'){const c=new THREE.CylinderGeometry(.0098,.0098,.046,18);c.translate(0,.010,0);extra('Shell','furn','shell',c);const d=new THREE.CylinderGeometry(.0102,.0102,.014,18);d.translate(0,-.018,0);extra('Shell','metal','brass',d);const e=new THREE.CylinderGeometry(.0112,.0112,.0022,18);e.translate(0,-.026,0);extra('Shell','metal','brass',e)}
 const G=new THREE.Group();G.name='Gun_'+name;let tris=0;const count={};
 for(const [node,ss] of Object.entries(B)){const N=new THREE.Group();N.name=node;G.add(N);for(const [surf,list] of Object.entries(ss)){let n=0;list.forEach(p=>n+=p.pos.length);const P=new Float32Array(n),Q=new Float32Array(n),C=new Float32Array(n);let o=0;
  for(const p of list){const c=new THREE.Color(p.tag==='furn'?furn:({metal:'#454b53',dark:'#2b2e33',poly:'#3a3f45',rubber:'#24262a',steel:'#959ca3',shell:'#944535',brass:'#c79d4c'})[p.tag]||Firearm.tags[p.tag]).convertSRGBToLinear();P.set(p.pos,o);Q.set(p.nor,o);for(let i=0;i<p.pos.length;i+=3){C[o+i]=c.r;C[o+i+1]=c.g;C[o+i+2]=c.b}o+=p.pos.length}
  const ge=new THREE.BufferGeometry();ge.setAttribute('position',new THREE.BufferAttribute(P,3));ge.setAttribute('normal',new THREE.BufferAttribute(Q,3));ge.setAttribute('color',new THREE.BufferAttribute(C,3));
  const map=new Map(),idx=[],kp=[],kn=[],kc=[];for(let i=0;i<n;i+=3){const k=[P[i],P[i+1],P[i+2],Q[i],Q[i+1],Q[i+2],C[i],C[i+1],C[i+2]].map(v=>v.toFixed(5)).join();let j=map.get(k);if(j===undefined){j=map.size;map.set(k,j);kp.push(P[i],P[i+1],P[i+2]);kn.push(Q[i],Q[i+1],Q[i+2]);kc.push(C[i],C[i+1],C[i+2])}idx.push(j)}
  const gi=new THREE.BufferGeometry();gi.setAttribute('position',new THREE.Float32BufferAttribute(kp,3));gi.setAttribute('normal',new THREE.Float32BufferAttribute(kn,3));gi.setAttribute('color',new THREE.Float32BufferAttribute(kc,3));gi.setIndex(idx);
  const M=new THREE.Mesh(gi,new THREE.MeshStandardMaterial({color:0xffffff,vertexColors:true,...Firearm.surface[surf]}));M.name=node+'_'+surf;N.add(M);tris+=idx.length/3;count[node]=(count[node]||0)+list.length}}
 const buf=await new Promise(res=>new THREE.GLTFExporter().parse(G,res,{binary:true}));const u=new Uint8Array(buf);let s='';for(let i=0;i<u.length;i+=8192)s+=String.fromCharCode(...u.subarray(i,i+8192));
 const box=new THREE.Box3().setFromObject(G);return {d:btoa(s),tris,count,box:[box.min.toArray(),box.max.toArray()].map(v=>v.map(x=>+x.toFixed(3)))}},[g,name,furn]);
fs.writeFileSync(out+'/tw_gun_'+name+'.glb',Buffer.from(r.d,'base64'));console.log(name,r.tris,JSON.stringify(r.count),JSON.stringify(r.box),fs.statSync(out+'/tw_gun_'+name+'.glb').size)}
await b.close();srv.close()})().catch(e=>{console.error(e);process.exit(1)})
