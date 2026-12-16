/* Gym: Seite für die Offline-Nutzung zwischenspeichern */
const CACHE="gym-v1";
const CORE=["./","index.html","gym.html","manifest.json","apple-touch-icon.png","icon-192.png"];
self.addEventListener("install",e=>{ e.waitUntil(caches.open(CACHE).then(c=>Promise.all(CORE.map(u=>c.add(new Request(u,{cache:"reload"})).catch(()=>{})))).then(()=>self.skipWaiting())); });
self.addEventListener("activate",e=>{ e.waitUntil((async()=>{ for(const k of await caches.keys()) if(k!==CACHE) await caches.delete(k); await self.clients.claim(); })()); });
self.addEventListener("push",e=>{ let d={}; try{ d=e.data?e.data.json():{}; }catch(err){ d={b:e.data?e.data.text():""}; }
  e.waitUntil(self.registration.showNotification(d.t||"Gym",{body:d.b||"",icon:"apple-touch-icon.png",badge:"icon-192.png",tag:d.id||undefined,data:{u:"gym.html"}})); });
self.addEventListener("notificationclick",e=>{ e.notification.close(); const url=new URL("gym.html",self.registration.scope).href;
  e.waitUntil((async()=>{ const all=await self.clients.matchAll({type:"window",includeUncontrolled:true});
    for(const c of all){ if("focus" in c){ await c.focus(); if("navigate" in c) return c.navigate(url).catch(()=>{}); return; } }
    return self.clients.openWindow(url); })()); });
self.addEventListener("fetch",e=>{
  const r=e.request; if(r.method!=="GET") return; const u=new URL(r.url);
  if(u.origin!==location.origin||u.pathname.endsWith("version.json")) return;
  e.respondWith((async()=>{ const c=await caches.open(CACHE), key=u.origin+u.pathname, hit=await c.match(key);
    const net=fetch(r).then(res=>{ if(res&&res.ok) c.put(key,res.clone()); return res; });
    if(hit){ e.waitUntil(net.catch(()=>{})); return hit; } try{ return await net; }catch(err){ return (await c.match("gym.html"))||Response.error(); } })());
});
