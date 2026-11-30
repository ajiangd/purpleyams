// Explore page: a map of cafés plus a list view. Every filter change re-queries
// /api/cafes and redraws the pins, the list and the counts without reloading.
(function () {
  const form = document.getElementById('filters');
  const results = document.getElementById('results');
  const detail = document.getElementById('detail');
  const exportLink = document.getElementById('export');
  const mapView = document.getElementById('map-view');
  const listView = document.getElementById('list-view');
  const countNote = document.getElementById('count-note');
  const nearBtn = document.getElementById('near-me');
  const { sprite: SPRITE, loggedIn, csrf } = window.YAMS;
  const CAMPUS_CENTER = { 1: [40.7295, -73.9965], 2: [40.6942, -73.9866] };
  const WALK_M_PER_MIN = 80, NEAR_MINUTES = 15;

  let all = JSON.parse(document.getElementById('cafes-data').textContent);
  let selected = null, timer = null, seq = 0, me = null, near = false;
  let view = new URLSearchParams(location.search).get('view') === 'list' ? 'list' : 'map';

  // Escape text from the database before putting it in HTML (prevents XSS).
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) =>
    ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const icon = (name, cls = '') => `<svg class="i ${cls}" aria-hidden="true"><use href="${SPRITE}#${name}"/></svg>`;
  const campusName = (c) => String(c.CampusName || '').replace(/^NYU\s+|\s+(Campus|School of Engineering)$/g, '');
  const city = (c) => (c.Address || '').split(', ')[1] || campusName(c);
  const photo = (c) => c.Photo
    ? `<div class="photo" style="background-image:url('${encodeURI(c.Photo)}')" role="img" aria-label="${esc(c.Name)}"></div>`
    : `<div class="photo ph" role="img" aria-label="${esc(c.Name)}">${icon('coffee')}</div>`;
  const campusId = () => (form.querySelector('input[name="campus"]:checked') || {}).value || '1';

  function meters(a, b) {
    const R = 6371000, rad = Math.PI / 180;
    const dLat = (b[0] - a[0]) * rad, dLng = (b[1] - a[1]) * rad;
    const h = Math.sin(dLat / 2) ** 2 + Math.cos(a[0] * rad) * Math.cos(b[0] * rad) * Math.sin(dLng / 2) ** 2;
    return 2 * R * Math.asin(Math.sqrt(h));
  }
  const origin = (c) => me || CAMPUS_CENTER[c.CampusID] || CAMPUS_CENTER[1];
  const walkMin = (c) => c.Lat === null ? null : Math.max(1, Math.round(meters(origin(c), [c.Lat, c.Lng]) / WALK_M_PER_MIN));
  const visible = () => near ? all.filter((c) => (walkMin(c) ?? 99) <= NEAR_MINUTES) : all;

  function card(c) {
    const tags = [];
    if (c.Wifi && c.Outlets) tags.push('Work-friendly'); else if (c.Wifi) tags.push('Wi-Fi');
    if (c.HasVegan) tags.push('Vegan bites');
    if (c.MinDrinkPrice !== null) tags.push(`Drinks from $${c.MinDrinkPrice.toFixed(2)}`);
    if (c.OpenNow) tags.push('Open now');
    return `<a class="card" href="/cafe/${Number(c.CafeID)}">${photo(c)}
      <div class="card-body">
        <div class="card-title"><h3>${esc(c.Name)}</h3>${c.Rating !== null ? `<span class="rating">${icon('star', 'sm')} ${c.Rating.toFixed(1)}</span>` : ''}</div>
        <div class="where">${icon('map-pin', 'sm')} ${esc(city(c))}, ${esc(campusName(c))}</div>
        <div class="tags">${tags.map((t) => `<span class="tag">${esc(t)}</span>`).join('')}</div>
        <div class="card-foot"><span>${esc(c.HoursNote || c.OperatingHrs)}</span>${icon('arrow-up-right')}</div>
      </div></a>`;
  }

  function detour(c) {
    const bits = [];
    if (c.MinDrinkPrice !== null) bits.push(`Grab a drink from $${c.MinDrinkPrice.toFixed(2)}`);
    if (c.Wifi && c.Outlets) bits.push('then plug in and settle into one of ' + Number(c.NumSeats) + ' seats');
    else if (c.NumSeats) bits.push('then settle into one of ' + Number(c.NumSeats) + ' seats');
    if (c.HasVegan) bits.push('and try a vegan bite');
    return bits.length ? bits.join(', ') + '.' : '';
  }

  function detailHtml(c) {
    const chips = [];
    if (c.Wifi) chips.push(`<span>${icon('wifi', 'sm')} Wi-Fi</span>`);
    if (c.Outlets) chips.push(`<span>${icon('power', 'sm')} Outlets</span>`);
    if (c.HasVegan) chips.push(`<span>${icon('leaf', 'sm')} Vegan food</span>`);
    if (c.NumSeats) chips.push(`<span>${icon('seat', 'sm')} ${Number(c.NumSeats)} seats</span>`);
    const reviews = Number(c.ReviewCount) || 0, mins = walkMin(c);
    const open = c.OpenNow === null ? '' :
      `<div>${icon('clock')} <span class="${c.OpenNow ? 'open-yes' : 'open-no'}">${c.OpenNow ? 'Open now' : 'Closed'}</span><span>· ${esc(c.HoursNote)}</span></div>`;
    const dir = 'https://www.google.com/maps/dir/?api=1&destination=' + encodeURIComponent(c.Name + ', ' + c.Address);
    const tip = detour(c);
    const save = loggedIn
      ? `<form method="post" action="/cafe/${Number(c.CafeID)}/want" style="display:contents">
           <input type="hidden" name="_csrf" value="${esc(csrf)}"><input type="hidden" name="back" value="${esc(location.pathname + location.search)}">
           <button class="round" title="Save to want-to-try" aria-label="Save to want-to-try">${icon('bookmark', 'lg')}</button></form>`
      : `<a class="round" href="/login?next=/explore" title="Log in to save" aria-label="Log in to save">${icon('bookmark', 'lg')}</a>`;
    return `<div style="position:relative">${photo(c)}
        ${c.Rating !== null && c.Rating >= 4.5 ? `<span class="fav-badge">${icon('sparkle', 'sm')} Neighborhood favorite</span>` : ''}
        <button class="close" type="button" aria-label="Close">${icon('x', 'lg')}</button></div>
      <div class="body">
        <span class="eyebrow">Café · ${esc(campusName(c))}</span>
        <h2><a href="/cafe/${Number(c.CafeID)}">${esc(c.Name)}</a></h2>
        <div class="meta">${c.Rating !== null ? `${icon('star')} <b>${c.Rating.toFixed(1)}</b>` : 'No rating yet'}
          <span>(${reviews} review${reviews === 1 ? '' : 's'})</span>${mins !== null ? `<span>· ${mins} min walk${me ? '' : ' from campus'}</span>` : ''}</div>
        <div class="chips2">${chips.join('')}</div>
        <div class="info">${open}<div>${icon('map-pin')} ${esc(c.Address)}</div></div>
        ${tip ? `<div class="detour"><b>The little detour</b><p>${esc(tip)}</p></div>` : ''}
        <div class="acts">
          <a class="btn" href="${dir}" target="_blank" rel="noopener">${icon('navigation')} Get directions</a>
          ${save}
        </div>
      </div>`;
  }

  // ---------------------------------------------------------------- map
  let map = null, pins = null, youLayer = null;
  const markers = new Map();
  if (window.L) {
    map = L.map('map', { zoomControl: false, maxZoom: 18 }).setView(CAMPUS_CENTER[campusId()], 16);
    L.control.zoom({ position: 'bottomright' }).addTo(map);
    const esri = 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/';
    L.tileLayer(esri + 'World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}', {
      maxZoom: 18, maxNativeZoom: 16,
      attribution: 'Map &copy; <a href="https://www.esri.com">Esri</a>, HERE, Garmin, &copy; OpenStreetMap contributors',
    }).addTo(map);
    L.tileLayer(esri + 'World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}', { maxZoom: 18, maxNativeZoom: 16 }).addTo(map);
    pins = L.layerGroup().addTo(map);
    youLayer = L.layerGroup().addTo(map);
    map.on('click', () => select(null));
    map.on('zoomend moveend', placeLabels);
  } else {
    view = 'list';   // map library couldn't load (offline?): fall back to the list
  }

  function pinIcon(c) {
    const rating = c.Rating !== null ? `<small>${c.Rating.toFixed(1)}</small>` : '';
    return L.divIcon({
      className: 'pin-icon', iconSize: [0, 0],
      html: `<div class="pin ${selected === c.CafeID ? 'sel' : ''}"><span class="pin-dot">${icon('coffee')}</span>
             <span class="pin-label">${esc(c.Name)}${rating}</span></div>`,
    });
  }

  // Show as many name labels as fit without overlapping; best-rated cafés get theirs first.
  function placeLabels() {
    if (!map) return;
    const placed = [];
    const items = [...markers.entries()].map(([id, m]) => ({ id, el: m.getElement(), c: all.find((x) => x.CafeID === id) }))
      .filter((x) => x.el && x.c);
    items.forEach(({ el }) => { const d = el.querySelector('.pin-dot'); if (d) placed.push(d.getBoundingClientRect()); });
    const hit = (r) => placed.some((p) => r.left < p.right + 4 && r.right > p.left - 4 && r.top < p.bottom + 2 && r.bottom > p.top - 2);
    items.sort((a, b) => (b.id === selected) - (a.id === selected) || (b.c.Rating ?? 0) - (a.c.Rating ?? 0));
    items.forEach(({ el }) => {
      const pin = el.querySelector('.pin'), label = el.querySelector('.pin-label');
      pin.classList.remove('no-label');
      const r = label.getBoundingClientRect();
      if (!pin.classList.contains('sel') && hit(r)) pin.classList.add('no-label'); else placed.push(r);
    });
  }

  function drawPins(fit) {
    if (!map) return;
    pins.clearLayers(); markers.clear();
    const pts = [];
    visible().forEach((c) => {
      if (c.Lat === null) return;
      const m = L.marker([c.Lat, c.Lng], { icon: pinIcon(c), title: c.Name, keyboard: true, riseOnHover: true })
        .on('click', () => select(c.CafeID));
      if (c.CafeID === selected) m.setZIndexOffset(1000);
      m.addTo(pins); markers.set(c.CafeID, m); pts.push([c.Lat, c.Lng]);
    });
    youLayer.clearLayers();
    if (near && me) {
      L.marker(me, { icon: L.divIcon({ className: 'pin-icon', iconSize: [0, 0], html: '<div class="you" style="transform:translate(-9px,-9px)"></div><div class="you-label">You are here</div>' }), interactive: false }).addTo(youLayer);
      pts.push(me);
    }
    if (fit && pts.length) {
      map.fitBounds(pts, { paddingTopLeft: [80, 110], paddingBottomRight: [selected ? 470 : 80, 90], maxZoom: 16 });
    } else if (fit) {
      map.setView(CAMPUS_CENTER[campusId()], 16);
    }
    setTimeout(placeLabels, 0);
  }

  function select(id) {
    const prev = selected;
    selected = id;
    [prev, id].forEach((k) => {
      const c = all.find((x) => x.CafeID === k), m = markers.get(k);
      if (c && m) { m.setIcon(pinIcon(c)); m.setZIndexOffset(k === id ? 1000 : 0); }
    });
    const c = all.find((x) => x.CafeID === id);
    if (!c) { detail.classList.remove('open'); detail.innerHTML = ''; setTimeout(placeLabels, 0); return; }
    detail.innerHTML = detailHtml(c);
    detail.classList.add('open');
    detail.querySelector('.close').addEventListener('click', () => select(null));
    if (map && c.Lat !== null && !map.getBounds().pad(-0.2).contains([c.Lat, c.Lng])) map.panTo([c.Lat, c.Lng]);
    setTimeout(placeLabels, 0);
  }

  // ---------------------------------------------------------------- views + filters
  function setView(v) {
    view = v;
    mapView.classList.toggle('hidden', v !== 'map');
    listView.classList.toggle('hidden', v !== 'list');
    document.querySelectorAll('[data-view]').forEach((b) => b.classList.toggle('on', b.dataset.view === v));
    if (v === 'map' && map) { map.invalidateSize(); setTimeout(placeLabels, 0); }
    syncUrl(cleanParams());
  }

  function cleanParams() {
    const params = new URLSearchParams(new FormData(form));
    for (const [k, v] of [...params]) if (!v) params.delete(k);
    return params;
  }

  function syncUrl(params) {
    if (view === 'list') params.set('view', 'list');
    history.replaceState(null, '', '/explore' + (params.toString() ? '?' + params : ''));
  }

  function render(fit) {
    const list = visible(), n = list.length, label = n + (n === 1 ? ' café' : ' cafés');
    document.querySelectorAll('[data-count]').forEach((el) => { el.textContent = near ? label + ' around you' : label; });
    countNote.textContent = near ? `· within ${NEAR_MINUTES} min walk` : '· around ' + (campusId() === '2' ? 'Tandon' : 'Main Campus');
    results.innerHTML = n ? list.map(card).join('') : '<p class="empty">No cafés match those filters.</p>';
    if (selected !== null && !list.some((c) => c.CafeID === selected)) select(null);
    drawPins(fit);
  }

  async function refresh() {
    const params = cleanParams();
    const mine = ++seq;
    const res = await fetch('/api/cafes?' + params.toString());
    if (mine !== seq || !res.ok) return;   // ignore out-of-order responses
    all = await res.json();
    exportLink.href = '/explore/export.csv?' + params.toString();
    syncUrl(params);
    render(true);
  }

  function setNear(on) {
    near = on;
    nearBtn.classList.toggle('on', on);
    nearBtn.setAttribute('aria-pressed', on);
    render(true);
  }
  nearBtn.addEventListener('click', () => {
    if (near) return setNear(false);
    if (!navigator.geolocation) { me = null; return setNear(true); }
    navigator.geolocation.getCurrentPosition(
      (pos) => { me = [pos.coords.latitude, pos.coords.longitude]; setNear(true); },
      () => { me = null; setNear(true); },   // location blocked: measure from campus instead
      { timeout: 6000, maximumAge: 60000 });
  });

  form.addEventListener('change', refresh);
  form.addEventListener('input', (e) => {
    if (e.target.type === 'search') { clearTimeout(timer); timer = setTimeout(refresh, 250); }
  });
  form.addEventListener('submit', (e) => { e.preventDefault(); refresh(); });
  // The campus switch lives in the top bar; it belongs to the form via form="filters".
  document.querySelectorAll('input[form="filters"]').forEach((el) => el.addEventListener('change', refresh));
  document.querySelectorAll('[data-view]').forEach((b) => b.addEventListener('click', () => setView(b.dataset.view)));
  const more = document.getElementById('more'), moreBtn = document.getElementById('more-toggle');
  moreBtn.addEventListener('click', () => {
    const open = more.classList.toggle('open');
    moreBtn.classList.toggle('on', open);
    moreBtn.setAttribute('aria-expanded', open);
  });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') select(null); });

  setView(view);
  render(true);
})();
