/* Service worker minimal: hanya agar browser menganggap situs ini bisa dipasang sebagai aplikasi.
   Sengaja TIDAK menyimpan (cache) halaman, supaya perubahan dari dasbor dan pembaruan website selalu langsung terlihat. */
self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',()=>{});
