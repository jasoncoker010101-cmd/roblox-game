(()=>{"use strict";
const canvas=document.getElementById("village-canvas");if(!canvas)return;
const ctx=canvas.getContext("2d"),W=960,H=540,FLOOR=420,WORLD=1800,keys=new Set();
const player={x:110,y:386,w:20,h:34,speed:190,facing:1},camera={x:0};
let lantern=false,last=0,noticeTime=0;
const status=document.getElementById("village-status"),prompt=document.getElementById("village-prompt"),notice=document.getElementById("village-message");
const paperX=1240;
function resize(){const r=canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio||1,2);canvas.width=Math.max(1,r.width*d);canvas.height=Math.max(1,r.height*d);ctx.setTransform(canvas.width/W,0,0,canvas.height/H,0,0);ctx.imageSmoothingEnabled=false;}
addEventListener("resize",resize);resize();
function box(x,y,w,h,color){ctx.fillStyle=color;ctx.fillRect(Math.round(x),Math.round(y),Math.round(w),Math.round(h));}
function say(t){notice.textContent=t;notice.hidden=false;noticeTime=4.5;}
function background(){
 const g=ctx.createLinearGradient(0,0,0,H);g.addColorStop(0,lantern?"#293e43":"#111d25");g.addColorStop(1,lantern?"#78836f":"#34413d");ctx.fillStyle=g;ctx.fillRect(0,0,W,H);
 for(let i=0;i<42;i++)box((i*137-camera.x*.12+W*5)%W,(i*71)%250,2,2,lantern?"#d7c99b":"#65716e");
 for(let i=0;i<8;i++){let x=i*270-camera.x*.22;box(x,300+(i%3)*18,240,140,lantern?"#506457":"#202e30");box(x+25,280+(i%3)*18,165,20,lantern?"#506457":"#202e30");}
}
function world(){
 box(0,FLOOR,W,H-FLOOR,lantern?"#68765d":"#252f2e");box(0,FLOOR+12,W,H-FLOOR-12,lantern?"#56634f":"#1d2727");
 for(let x=0;x<WORLD;x+=48){let sx=x-camera.x;if(sx>-48&&sx<W+48){box(sx,FLOOR+(x/48%2)*4,24,3,lantern?"#87906a":"#39433c");box(sx+30,FLOOR+30,4,3,lantern?"#a49a70":"#3c4540");}}
 const houses=[{x:270,w:155,h:112},{x:720,w:190,h:142},{x:1320,w:170,h:120}];
 for(const h of houses){let x=h.x-camera.x;box(x,FLOOR-h.h,h.w,h.h,lantern?"#9a9479":"#414744");box(x-12,FLOOR-h.h-18,h.w+24,22,lantern?"#5c6256":"#2c3535");box(x+h.w*.42,FLOOR-55,32,55,lantern?"#554b3e":"#272e2c");box(x+22,FLOOR-h.h+28,28,24,lantern?"#d2c58e":"#252e30");box(x+h.w-52,FLOOR-h.h+28,28,24,lantern?"#d2c58e":"#252e30");}
 for(const x0 of [90,530,610,1050,1160,1610,1710]){let x=x0-camera.x;box(x,FLOOR-75,10,75,lantern?"#4a4a38":"#202a28");box(x-25,FLOOR-112,60,46,lantern?"#65735a":"#293631");box(x-15,FLOOR-130,40,25,lantern?"#65735a":"#293631");}
 if(lantern){for(const m of [{x:430,w:150,h:80},{x:940,w:180,h:105},{x:1450,w:130,h:65}]){let x=m.x-camera.x;box(x,FLOOR-m.h,m.w,m.h,"rgba(213,194,137,.25)");box(x+12,FLOOR-m.h+12,m.w-24,5,"#c9bd8d");box(x+m.w*.46,FLOOR-42,18,42,"#3d4942");}ctx.fillStyle="#e1d1a3";ctx.font="12px monospace";ctx.fillText("THE REMEMBERED",W-190,36);}
 else{ctx.fillStyle="#89938a";ctx.font="12px monospace";ctx.fillText("THE FORGOTTEN",W-170,36);}
}
function render(){
 background();world();
 let px=paperX-camera.x;box(px-10,FLOOR-7,22,5,"#c4b995");box(px-7,FLOOR-13,16,7,"#d8d0b0");
 // Temporary controller marker. Replace with approved artist-made animated sprite.
 let x=player.x-camera.x;box(x+5,player.y+9,10,25,"#d4c6a1");box(x+3,player.y,14,12,"#b5a17e");box(x+(player.facing>0?12:4),player.y+4,3,3,"#1b2525");box(x+4,player.y+30,5,4,"#242b29");box(x+12,player.y+30,5,4,"#242b29");
 if(lantern){ctx.globalAlpha=.2;ctx.fillStyle="#f0d99a";ctx.beginPath();ctx.arc(x+10,player.y+14,82,0,Math.PI*2);ctx.fill();ctx.globalAlpha=1;box(x+(player.facing>0?20:-4),player.y+13,5,5,"#ffe5a1");}
 // Child placeholder: geometry only; no final child art or animation yet.
 let cx=1455-camera.x;box(cx,FLOOR-24,13,20,lantern?"#d8cda7":"#78827a");box(cx-3,FLOOR-32,19,10,lantern?"#c6b78f":"#64716a");box(cx+18,FLOOR-5,24,3,lantern?"#d6c99c":"#8b927c");
 if(!lantern)box(0,0,W,H,"rgba(4,8,11,.13)");
}
function update(dt){let m=0;if(keys.has("ArrowLeft")||keys.has("a"))m--;if(keys.has("ArrowRight")||keys.has("d"))m++;player.x=Math.max(0,Math.min(WORLD-player.w,player.x+m*player.speed*dt));if(m)player.facing=m;camera.x=Math.max(0,Math.min(WORLD-W,player.x-W*.38));let near=Math.abs(player.x+10-paperX)<62;prompt.textContent=near?"F  Examine the drawing":"A / D or ← / → to move · E  Memory Lantern";status.textContent=lantern?"LANTERN ON":"LANTERN OFF";if(noticeTime>0&&(noticeTime-=dt)<=0)notice.hidden=true;}
function interact(){if(Math.abs(player.x+10-paperX)<62)say("A child's drawing. A small house. A figure in its window. You recognise the humming, but not the tune.");else{lantern=!lantern;say(lantern?"The lantern catches something the dark was hiding.":"The remembered shapes fade away.");}}
function frame(t){let dt=Math.min((t-last)/1000||0,.04);last=t;update(dt);render();requestAnimationFrame(frame);}
document.addEventListener("keydown",e=>{let k=e.key.length===1?e.key.toLowerCase():e.key;if(["ArrowLeft","ArrowRight"," ","ArrowUp","ArrowDown"].includes(e.key))e.preventDefault();keys.add(k);if((k==="e"||k==="f")&&!e.repeat)interact();if(e.key==="Escape")document.getElementById("exit-village").click();});
document.addEventListener("keyup",e=>keys.delete(e.key.length===1?e.key.toLowerCase():e.key));addEventListener("blur",()=>keys.clear());
document.querySelectorAll("[data-move]").forEach(b=>{let k=b.dataset.move,down=e=>{e.preventDefault();keys.add(k);},up=e=>{e.preventDefault();keys.delete(k);};b.addEventListener("pointerdown",down);["pointerup","pointercancel","pointerleave"].forEach(n=>b.addEventListener(n,up));});
document.getElementById("lantern-button").addEventListener("click",interact);
document.getElementById("exit-village").addEventListener("click",()=>{keys.clear();document.getElementById("village-screen").hidden=true;document.getElementById("main-menu").hidden=false;document.getElementById("main-menu").classList.add("active");});
requestAnimationFrame(frame);
})();