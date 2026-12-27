// Runs only inside the iPhone app: real photo library instead of samples and file pickers.
(() => {
const lib = window.Capacitor?.Plugins?.PhotoLib;
if (!lib) return;
const url = async (id, side) => window.Capacitor.convertFileSrc((await lib.image({ id, side })).url);
const BLANK = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7';

samples = false; photos = []; mode = 'app';
$('delsec').hidden = true;  // iPhone always asks before deleting
$('ask').hidden = true;
$('vsave').remove();

// Thumbnails load only when a tile comes near the screen.
const thumbs = new Map(), ready = new Map();
const thumb = p => {
  if (!thumbs.has(p.asset)) thumbs.set(p.asset, url(p.asset, 400).then(u => { ready.set(p.asset, u); return u; }));
  return thumbs.get(p.asset);
};
const near = new IntersectionObserver(entries => entries.forEach(e => {
  if (!e.isIntersecting) return;
  near.unobserve(e.target);
  thumb(e.target.photo).then(u => {
    e.target.src = u;
    e.target.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 300 });
  }).catch(() => {});
}), { rootMargin: '600px' });
img = p => {
  const i = el('img'); i.alt = p.name;
  if (!p.asset) { i.src = p.url; return i; }
  i.decoding = 'async';
  if (ready.has(p.asset)) { i.src = ready.get(p.asset); return i; }  // no blink on redraw
  i.src = BLANK; i.photo = p; near.observe(i);
  return i;
};

async function refresh() {
  const { status } = await lib.access();
  if (status === 'denied') { ask(); return; }
  $('ask').hidden = true;
  $('access').textContent = status === 'limited' ? 'Allow all photos' : 'Refresh';
  $('access').onclick = status === 'limited' ? () => lib.openSettings() : refresh;
  const old = new Map(photos.filter(p => p.asset).map(p => [p.asset, p]));
  const found = (await lib.list()).photos;
  photos = found.map(f => ({
    id: old.get(f.id)?.id ?? next++, asset: f.id, name: f.name, date: new Date(f.time), bytes: f.size,
    album: f.album, fav: f.favorite, w: f.width, h: f.height, url: old.get(f.id)?.url, sig: old.get(f.id)?.sig,
  }));
  render();
}
function ask() {
  $('askh').textContent = 'Allow Gallery to use your photos?';
  $('askp').textContent = 'Choose "Allow Full Access" so Gallery can show all your photos and delete the ones you pick. iPhone asks you again before anything is deleted.';
  $('folders').hidden = true; $('deny').hidden = true;
  $('allow').hidden = false; $('allow').textContent = 'Open iPhone settings';
  $('allow').onclick = () => lib.openSettings();
  $('ask').hidden = false;
}

// The full size picture is fetched when it is first opened.
const showPage = show;
show = async () => {
  const p = list[at];
  if (p.asset && !p.url) {
    try { p.url = await url(p.asset, 3000); } catch { p.url = await thumb(p); }
    if (list[at] !== p) return;
  }
  showPage();
};
const openEdit = $('edit').onclick;
$('edit').onclick = () => { if (list[at].url) openEdit(); };

// Look for similar photos with small previews.
scan = async () => {
  if (scanning) return;
  scanning = true;
  let p, done = 0;
  const repaint = () => { const y = $('main').scrollTop; render(); $('main').scrollTop = y; };
  while ((p = photos.find(x => x.sig === undefined))) {
    try {
      const im = new Image();
      im.src = p.asset ? await thumb(p) : p.url;
      await im.decode();
      p.sig = fingerprint(im);
      if (p.w) p.sig.px = p.w * p.h;
    } catch { p.sig = null; }
    if (++done % 300 === 0 && $('viewer').hidden) repaint();
  }
  scanning = false;
  if (done && $('viewer').hidden) repaint();
};

// iOS asks "Delete?" itself, so no second question from the app.
askDelete = async ids => {
  const chosen = photos.filter(p => ids.includes(p.id));
  const real = chosen.filter(p => p.asset).map(p => p.asset);
  if (real.length && !(await lib.remove({ ids: real })).deleted) return;
  pending = ids;
  $('yes').onclick();
};

// Edited copies go into the iPhone library as new photos. The original stays.
window.keepCopy = async (copy, blob) => {
  const data = await new Promise(resolve => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result.split(',')[1]);
    reader.readAsDataURL(blob);
  });
  try {
    copy.asset = (await lib.save({ data })).id;
    $('info').textContent = 'Saved to your photos';
  } catch { $('info').textContent = 'Could not save to your photos'; }
  $('info').hidden = false;
};

$('fav').addEventListener('click', () => {
  const p = list[at];
  if (p.asset) lib.favorite({ id: p.asset, value: p.fav });
});

// Pick up photos taken while the app was in the background.
document.addEventListener('visibilitychange', () => {
  if (!document.hidden && $('viewer').hidden && $('editor').hidden) refresh();
});

render();
refresh();
})();
