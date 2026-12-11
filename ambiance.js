/* Ambiance éditoriale — interactions communes à toutes les pages (refonte du 18/11/2026).
   Sans bibliothèque. Ne s'active que si la balise <html> porte la classe « amb ».
   - couleur d'accent de chaque photo (calculée d'avance, contraste d'au moins 6:1 sur le fond nuit) ;
   - lueur d'ambiance qui prend la couleur de la photo la plus visible ;
   - barre de lecture, numéros de section ;
   - couverture de l'accueil qui réagit au curseur et au doigt ;
   - photos qui glissent légèrement dans leur cadre sous le curseur (jamais au défilement) ;
   - galeries en bande sur téléphone, avec filet de progression ; visionneuse qui suit le doigt ;
   - apparitions des textes au défilement.
   Tout s'arrête si le visiteur a demandé à réduire les animations.
   10/12/2026 (fluidité) : retrait du décor et de l'image d'ouverture « live-hero » (plus utilisés sur aucune page)
   et du décor qui suivait la souris sur toute la page ; mesures de mise en page regroupées. */
(() => {
  'use strict';

  const root = document.documentElement;
  if (!root.classList.contains('amb')) return;

  const reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  const finePointer = window.matchMedia('(hover: hover) and (pointer: fine)');
  const motion = () => (reduce.matches ? 0 : 1);
  // Le panneau « Affichage » a été retiré le 25/11/2026 : on efface le réglage qu'il avait pu enregistrer.
  try { window.localStorage.removeItem('gs-affichage'); } catch (e) { /* stockage indisponible */ }
  // 10/12/2026 (fluidité) : --motion est réglé par ambiance.css selon la préférence du système (plus d'écriture sur <html>).
  root.classList.add('amb-js');
  /* 10/12/2026 (fluidité) : les mesures de mise en page attendent la fin de tous les scripts de la page (ils sont chargés
     avec « defer », donc avant DOMContentLoaded). Chaque script pose d'abord ses classes ; le navigateur ne calcule
     la page qu'une fois, au lieu d'une fois par script (trois calculs complets de 0,4 s sur téléphone auparavant). */
  const apresScripts = (fn) => {
    if (document.readyState === 'complete') fn();
    else document.addEventListener('DOMContentLoaded', fn, { once: true });
  };
  /* 10/12/2026 : sur le lien privé, le site est affiché dans un cadre intégré (claude.ai). Dans un cadre venu d'un autre
     site, la marge d'un observateur (« rootMargin ») est ignorée, sauf si l'on observe la page elle-même (root: document).
     Sur le vrai site, cela ne change rien. */
  const racineIO = (() => {
    try { new IntersectionObserver(() => {}, { root: document }); return document; } catch (e) { return null; }
  })();
  const apresChargement = (fn) => {
    if (document.readyState === 'complete') fn();
    else window.addEventListener('load', fn, { once: true });
  };
  const net = navigator.connection || {};
  const reseauEconome = () => !!(net.saveData || /(^|-)2g$/.test(net.effectiveType || ''));

  /* Couleur dominante de chaque photo, écrite sur la photo par le générateur du portfolio (depuis le 24/11/2026) :
     data-tone="#rrggbb", ou "nb" pour une photo en noir et blanc (ton os). */
  const NEUTRAL = '#d9d2c7';
  function toneOf(img) {
    const own = img.getAttribute('data-tone');
    if (!own) return undefined;
    return own === 'nb' ? NEUTRAL : own;
  }

  /* 1. Chaque photo reçoit sa couleur */
  const toned = [];
  document.querySelectorAll('main img').forEach((img) => {
    const tone = toneOf(img);
    if (!tone) return;
    const holder = img.closest('figure, .service-hero') || img.parentElement;
    if (holder.classList.contains('amb-toned')) return;
    holder.style.setProperty('--tone', tone);
    holder.classList.add('amb-toned');
    toned.push(holder);
  });

  /* 2. Chaque section prend la couleur de sa première photo, sinon celle de la dernière photo vue.
        Une ouverture sans photo prend la couleur de la première photo de la page. */
  let lastTone = toned.length ? toned[0].style.getPropertyValue('--tone') : null;
  document.querySelectorAll('main > section, main > header, main > div, main > nav, body > aside.social-stage').forEach((section) => {
    const inside = Array.from(section.querySelectorAll('.amb-toned'));
    if (section.classList.contains('amb-toned')) inside.unshift(section);
    if (inside.length) {
      if (!section.classList.contains('amb-toned')) section.style.setProperty('--tone', inside[0].style.getPropertyValue('--tone'));
      lastTone = inside[inside.length - 1].style.getPropertyValue('--tone');
    } else if (lastTone) {
      section.style.setProperty('--tone', lastTone);
    }
  });
  /* Un bloc qui accompagne une photo (citation finale…) prend la couleur de cette photo */
  document.querySelectorAll('.selection-finale').forEach((block) => {
    const first = block.querySelector('.amb-toned');
    if (first) block.style.setProperty('--tone', first.style.getPropertyValue('--tone'));
  });
  if (toned.length) root.style.setProperty('--amb-tone', toned[0].style.getPropertyValue('--tone'));

  /* 3. Lueur d'ambiance : la photo la plus visible donne sa couleur au fond.
        10/12/2026 (fluidité) : pendant le défilement, la couleur n'est plus écrite sur <html> (toute la page était recalculée
        à chaque changement de photo, soit un à-coup sur téléphone) mais seulement là où elle se voit : la lueur (.amb-lueur,
        un vrai élément qui remplace body::before) et la barre de lecture ; tactile.js la reprend pour l'onde du doigt.
        Elle n'est écrite que si elle change. Une page qui a sa propre teinte (body[data-teinte]) la garde : rien ne change. */
  if ('IntersectionObserver' in window && toned.length && !document.body.hasAttribute('data-teinte')) {
    const lueur = document.createElement('div');
    lueur.className = 'amb-lueur';
    lueur.setAttribute('aria-hidden', 'true');
    document.body.prepend(lueur);
    document.body.classList.add('amb-avec-lueur');
    const ratios = new Map();
    let glowTone = '';
    const glow = new IntersectionObserver((entries) => {
      entries.forEach((entry) => ratios.set(entry.target, entry.intersectionRatio));
      let best = null;
      let max = 0;
      ratios.forEach((ratio, el) => { if (ratio > max) { max = ratio; best = el; } });
      if (best && max > 0.15) {
        const tone = best.style.getPropertyValue('--tone');
        if (tone === glowTone) return;
        glowTone = tone;
        lueur.style.setProperty('--amb-glow', tone);
        bar.firstChild.style.setProperty('--amb-tone', tone);
      }
    }, { threshold: [0, 0.15, 0.3, 0.5, 0.7, 1] });
    toned.forEach((el) => glow.observe(el));
  }

  /* 4. Photos chargées d'avance (10/12/2026, fluidité).
        Le navigateur ne demande une photo « lazy » qu'à l'approche de l'écran ; dans le cadre du lien privé, il attendait
        même qu'elle soit à l'écran : elle restait noire près d'une seconde, au téléphone comme à l'ordinateur.
        Ici, une fois la page chargée (pour ne jamais retarder les photos du premier écran), les photos des trois écrans
        suivants et de l'écran précédent sont demandées d'avance, les plus proches d'abord, trois à la fois.
        Une bande que l'on fait glisser à l'horizontale est demandée en entier.
        En mode « économie de données » ou en réseau très lent, le navigateur garde son propre rythme. */
  if ('IntersectionObserver' in window && !reseauEconome()) {
    const BANDES = '.home-mosaique, .editorial-gallery, .sc-trio, .sc-planche, .serie-autres';
    const groupes = new Map();
    document.querySelectorAll('img[loading="lazy"]').forEach((img) => {
      if (!img.getAttribute('src') && !img.getAttribute('srcset')) return;
      const cible = img.closest(BANDES) || img;
      if (!groupes.has(cible)) groupes.set(cible, []);
      groupes.get(cible).push(img);
    });
    if (groupes.size) {
      const attente = new Map(); // photo -> sa hauteur dans la page (lue quand elle entre dans la zone)
      const lancees = new WeakSet();
      let enCours = 0;
      const distance = (y) => { const d = y - window.scrollY; return d >= 0 ? d : -2 * d; };
      const demander = () => {
        while (enCours < 3 && attente.size) {
          let img = null;
          let min = Infinity;
          attente.forEach((y, el) => { const d = distance(y); if (d < min) { min = d; img = el; } });
          attente.delete(img);
          if (img.complete || lancees.has(img)) continue;
          lancees.add(img);
          enCours += 1;
          let fini = false;
          const fin = () => { if (!fini) { fini = true; enCours -= 1; demander(); } };
          img.addEventListener('load', fin, { once: true });
          img.addEventListener('error', fin, { once: true });
          window.setTimeout(fin, 6000);
          img.loading = 'eager';
        }
      };
      const zone = new IntersectionObserver((entries) => {
        const y0 = window.scrollY;
        entries.forEach((entry) => {
          const imgs = groupes.get(entry.target);
          if (entry.isIntersecting) {
            imgs.forEach((img, i) => { if (!img.complete && !lancees.has(img)) attente.set(img, entry.boundingClientRect.top + y0 + i); });
          } else {
            imgs.forEach((img) => attente.delete(img));
          }
        });
        demander();
      }, { root: racineIO, rootMargin: '100% 0px 300% 0px' });
      apresChargement(() => groupes.forEach((imgs, cible) => zone.observe(cible)));
    }
  }

  /* 4 bis. Page suivante demandée d'avance (10/12/2026, fluidité).
        Au survol d'un lien (souris), dès que le doigt le touche, ou quand il reçoit le focus au clavier, la page visée
        est demandée tout de suite ; les pages du menu le sont quand la page est au calme, une par une (le navigateur
        reste libre pour le doigt entre deux). Au clic, elle est déjà là.
        Seules les pages du site sont concernées (pas les photos en grand ni les liens externes). */
  if (!reseauEconome()) {
    const demandees = new Set([window.location.href.split('#')[0]]);
    const lienPrefetch = (() => { const l = document.createElement('link'); return !!(l.relList && l.relList.supports && l.relList.supports('prefetch')); })();
    const pageDe = (a) => {
      if (!a || a.hasAttribute('download') || (a.target && a.target !== '_self')) return '';
      let u;
      try { u = new URL(a.getAttribute('href'), window.location.href); } catch (e) { return ''; }
      if (u.origin !== window.location.origin || !/^https?:$/.test(u.protocol) || !/(\/|\.html?)$/i.test(u.pathname)) return '';
      u.hash = '';
      return u.href;
    };
    const demanderPage = (url, ensuite) => {
      if (!url || demandees.has(url) || demandees.size > 20) { if (ensuite) ensuite(); return; }
      demandees.add(url);
      if (lienPrefetch) {
        const l = document.createElement('link');
        l.rel = 'prefetch';
        l.href = url;
        if (ensuite) {
          l.addEventListener('load', ensuite, { once: true });
          l.addEventListener('error', ensuite, { once: true });
        }
        document.head.appendChild(l);
      } else if (window.fetch) {
        window.fetch(url, { credentials: 'same-origin', mode: 'same-origin', priority: 'low' }).catch(() => {}).then(ensuite);
      }
    };
    const lienSous = (e) => (e.target instanceof Element ? e.target.closest('a[href]') : null);
    let survol = 0;
    document.addEventListener('pointerover', (e) => {
      if (e.pointerType !== 'mouse') return;
      const a = lienSous(e);
      window.clearTimeout(survol);
      if (a) survol = window.setTimeout(() => demanderPage(pageDe(a)), 70);
    }, { passive: true });
    document.addEventListener('pointerdown', (e) => demanderPage(pageDe(lienSous(e))), { passive: true, capture: true });
    document.addEventListener('focusin', (e) => demanderPage(pageDe(lienSous(e))));
    const auCalme = (fn) => (window.requestIdleCallback ? window.requestIdleCallback(fn, { timeout: 4000 }) : window.setTimeout(fn, 800));
    const suivante = (pages) => {
      const url = pages.shift();
      if (url) demanderPage(url, () => auCalme(() => suivante(pages)));
    };
    apresChargement(() => auCalme(() => {
      const pages = Array.from(document.querySelectorAll('.dock a[href], .site-header nav a[href]')).map(pageDe).filter(Boolean);
      suivante(Array.from(new Set(pages)).slice(0, 6));
    }));
  }

  /* 5. Barre de lecture */
  const bar = document.createElement('div');
  bar.className = 'amb-progress';
  bar.setAttribute('aria-hidden', 'true');
  bar.appendChild(document.createElement('span'));
  document.body.appendChild(bar);

  /* 6. Numéros de section géants, repris des surtitres « 01 / … » */
  document.querySelectorAll('main section, main header, body > aside.social-stage').forEach((section) => {
    const span = section.querySelector(':scope > .live-kicker > span, :scope > div > .live-kicker > span, :scope > .eyebrow > span, .live-heading .live-kicker > span, .social-kicker > span');
    const n = span ? span.textContent.trim() : '';
    if (!/^\d{2}$/.test(n) || section.querySelector('.amb-index')) return;
    const p = document.createElement('p');
    p.className = 'amb-index';
    p.setAttribute('aria-hidden', 'true');
    p.textContent = n;
    section.classList.add('amb-has-index');
    section.prepend(p);
  });

  /* 7 ter. Une façon magazine (accueil) : la couverture répond au curseur et au doigt.
     Ordinateur : un viseur d'appareil photo, une lumière douce et un peu de profondeur suivent le curseur ; un clic fait la mise au point.
     Téléphone : la photo est plus large que l'écran ; on la fait glisser du doigt pour voir les deux bras.
     Au chargement, une seule fois : un court travelling (téléphone) puis une mise au point sur le visage.
     Rien ne tourne en boucle. Avec « moins d'animations », seul le glisser au doigt reste : la photo suit le doigt, sans élan. */
  const une = document.querySelector('.une');
  const unePhoto = une && une.querySelector('.une-photo');
  const uneImg = unePhoto && unePhoto.querySelector('img');
  if (une && unePhoto && uneImg) {
    const couche = (cls, txt) => {
      const el = document.createElement('span');
      el.className = cls;
      el.setAttribute('aria-hidden', 'true');
      if (txt) el.textContent = txt;
      unePhoto.appendChild(el);
      return el;
    };
    couche('une-lumiere');
    const viseur = couche('une-viseur');
    couche('une-glisser', '← Glissez →');
    const large = window.matchMedia('(min-width: 901px)');
    let cx = 0; let cy = 0; let tx = 0; let ty = 0; // viseur : position affichée et visée (px dans le cadre)
    let px = 0; let py = 0; let qx = 0; let qy = 0; // profondeur : de -1 à 1
    let pan = 0.43; // téléphone : 0 = bras gauche, 1 = bras droit
    let raf = 0; let actif = false; let finNet = 0; let finDoigt = 0; let travelling = 0; let glisse = null;
    const cadre = () => unePhoto.getBoundingClientRect();
    const poser = () => {
      unePhoto.style.setProperty('--vx', cx.toFixed(1) + 'px');
      unePhoto.style.setProperty('--vy', cy.toFixed(1) + 'px');
      une.style.setProperty('--ux', px.toFixed(3));
      une.style.setProperty('--uy', py.toFixed(3));
    };
    const pas = () => {
      raf = 0;
      cx += (tx - cx) * 0.3;
      cy += (ty - cy) * 0.3;
      px += (qx - px) * 0.08;
      py += (qy - py) * 0.08;
      poser();
      if (Math.abs(tx - cx) + Math.abs(ty - cy) > 0.5 || Math.abs(qx - px) + Math.abs(qy - py) > 0.004) raf = window.requestAnimationFrame(pas);
    };
    const relancer = () => { if (!raf) raf = window.requestAnimationFrame(pas); };
    const viser = (x, y) => {
      const r = cadre();
      if (!r.width || x < r.left || x > r.right || y < r.top || y > r.bottom) return false;
      tx = x - r.left;
      ty = y - r.top;
      if (!une.classList.contains('is-vise') || une.classList.contains('is-invite')) { cx = tx; cy = ty; }
      qx = large.matches ? (tx / r.width) * 2 - 1 : 0;
      qy = large.matches ? (ty / r.height) * 2 - 1 : 0;
      actif = true;
      une.classList.remove('is-invite');
      une.classList.add('is-vise');
      relancer();
      return true;
    };
    const lacher = () => {
      une.classList.remove('is-vise');
      qx = 0;
      qy = 0;
      relancer();
    };
    const mettreAuPoint = () => {
      une.classList.remove('is-net');
      void viseur.offsetWidth; // relance l'effet à chaque fois
      une.classList.add('is-net');
      window.clearTimeout(finNet);
      finNet = window.setTimeout(() => une.classList.remove('is-net'), 650);
    };
    const placer = (v) => {
      pan = Math.max(0, Math.min(1, v));
      unePhoto.style.setProperty('--pan', pan.toFixed(4));
    };
    // Largeur de photo cachée sur les côtés (cadre du téléphone) : c'est la course du glisser.
    const debord = () => {
      const r = cadre();
      const W = uneImg.naturalWidth || 2400;
      const H = uneImg.naturalHeight || 1350;
      return Math.max(0, (uneImg.getBoundingClientRect().height / H) * W - r.width);
    };
    // Où tombe un point de la photo (en fractions de sa largeur et de sa hauteur) dans le cadre affiché.
    const pointImage = (fx, fy) => {
      const ri = uneImg.getBoundingClientRect();
      const rf = cadre();
      const W = uneImg.naturalWidth || 2400;
      const H = uneImg.naturalHeight || 1350;
      const cs = window.getComputedStyle(uneImg);
      const s = cs.objectFit === 'contain' ? Math.min(ri.width / W, ri.height / H) : Math.max(ri.width / W, ri.height / H);
      const pos = (cs.objectPosition.match(/-?[\d.]+%/g) || ['50%', '50%']).map((v) => parseFloat(v) / 100);
      return { x: ri.left - rf.left + (ri.width - W * s) * pos[0] + W * s * fx, y: ri.top - rf.top + (ri.height - H * s) * pos[1] + H * s * fy };
    };
    une.addEventListener('pointerdown', (e) => {
      if (e.target.closest('a, button')) return;
      const r = cadre();
      if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) return;
      window.cancelAnimationFrame(travelling);
      travelling = 0;
      actif = true;
      if (!large.matches && e.isPrimary) {
        glisse = { x: e.clientX, depart: pan, course: debord(), id: e.pointerId };
        try { une.setPointerCapture(e.pointerId); } catch (err) { /* rien */ }
      }
      if (motion() && (e.pointerType !== 'mouse' || finePointer.matches)) {
        window.clearTimeout(finDoigt);
        viser(e.clientX, e.clientY);
        mettreAuPoint();
      }
    }, { passive: true });
    une.addEventListener('pointermove', (e) => {
      if (glisse && e.pointerId === glisse.id && glisse.course > 0) {
        placer(glisse.depart - (e.clientX - glisse.x) / glisse.course);
        if (Math.abs(e.clientX - glisse.x) > 8) une.classList.add('a-glisse');
      }
      if (!motion()) return;
      if (e.pointerType === 'mouse') {
        if (!finePointer.matches) return;
        if (!viser(e.clientX, e.clientY)) lacher();
        return;
      }
      if (glisse) viser(e.clientX, e.clientY);
    }, { passive: true });
    const fin = (e) => {
      if (glisse && e.pointerId === glisse.id) glisse = null;
      if (e.pointerType === 'mouse') {
        if (e.type === 'pointerleave') lacher();
        return;
      }
      window.clearTimeout(finDoigt);
      finDoigt = window.setTimeout(lacher, 700);
    };
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((t) => une.addEventListener(t, fin));
    // Invitation, une seule fois : sur téléphone, un aller-retour vers la main levée ; puis le viseur fait le point sur le visage.
    const viserVisage = () => {
      if (actif) return;
      const p = pointImage(0.46, 0.34);
      tx = p.x; cx = p.x; ty = p.y; cy = p.y; qx = 0; qy = 0;
      poser();
      une.classList.add('is-vise', 'is-invite');
      window.setTimeout(() => { if (!actif) mettreAuPoint(); }, 380);
      window.setTimeout(() => { if (!actif) une.classList.remove('is-vise', 'is-invite'); }, 1700);
    };
    const invitation = () => {
      if (actif || !motion()) return;
      const r = cadre();
      if (!r.width || r.bottom < 0 || r.top > window.innerHeight) return;
      if (large.matches || debord() < 20) { viserVisage(); return; }
      const centre = pan;
      const duree = 2400;
      let t0 = 0;
      const tour = (t) => {
        if (actif) { travelling = 0; return; }
        if (!t0) t0 = t;
        const k = Math.min(1, (t - t0) / duree);
        placer(centre - (centre - 0.06) * Math.sin(Math.PI * k) ** 2);
        if (k < 1) travelling = window.requestAnimationFrame(tour);
        else { travelling = 0; placer(centre); viserVisage(); }
      };
      travelling = window.requestAnimationFrame(tour);
    };
    const lancer = () => window.setTimeout(invitation, 700);
    if (uneImg.complete) lancer(); else uneImg.addEventListener('load', lancer, { once: true });
  }

  /* 8. Apparitions au défilement : seulement ce qui est encore sous la ligne de flottaison */
  const revealed = [];
  const revealAll = () => revealed.forEach((el) => el.classList.add('is-visible'));
  // À l'impression, tout le texte doit être là, même ce qui n'a pas encore défilé à l'écran.
  window.addEventListener('beforeprint', revealAll);
  if ('IntersectionObserver' in window && motion()) {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        const el = entry.target;
        el.classList.add('is-visible');
        io.unobserve(el);
      });
    }, { root: racineIO, rootMargin: '0px 0px -8% 0px', threshold: 0.1 });
    const order = new Map();
    const limit = window.innerHeight * 0.92;
    const skip = '.une, figure, dialog, .cookie-banner, .editorial-links > a, table, details, .legal-nav';
    const candidates = Array.from(document.querySelectorAll('main :is(h1, h2, h3, blockquote, .live-kicker, .eyebrow, p, .live-button, .button-link, .live-text-link, .editorial-links > a), body > aside.social-stage :is(h2, .social-kicker, .social-stage-intro, .social-card, .social-stage-note)'))
      .filter((el) => {
        // Le compteur de photos des séries est fixé en bas de l'écran : il n'entrerait jamais dans la zone d'apparition
        // et resterait invisible. series.js (ou conventions.js) le montre et le cache lui-même.
        if (el.matches('.caption-sr-only, .amb-index, .serie-compteur')) return false;
        const inside = el.parentElement && el.parentElement.closest(skip);
        return !(inside || (el.closest('figure') && !el.matches('.editorial-links > a')));
      });
    // 10/12/2026 (fluidité) : toutes les positions sont lues d'abord (une seule mise en page), puis les classes sont posées.
    // Lire puis écrire élément par élément obligeait le téléphone à recalculer la page des centaines de fois au chargement.
    // La lecture attend que les autres scripts aient posé leurs classes (voir apresScripts).
    apresScripts(() => {
      const below = candidates.filter((el) => el.getBoundingClientRect().top >= limit);
      below.forEach((el) => {
        const parent = el.parentElement;
        const i = order.get(parent) || 0;
        order.set(parent, i + 1);
        el.style.setProperty('--delay', (Math.min(i, 5) * 0.08).toFixed(2) + 's');
        el.classList.add('amb-reveal');
        revealed.push(el);
        io.observe(el);
      });
    });
    /* Les photos n'ont pas d'animation au défilement : elles ne réagissent qu'au survol. */
  }

  /* 9. Barre de lecture (les photos ne bougent pas au défilement).
        10/12/2026 (fluidité) : l'avancée est écrite sur la barre elle-même, plus sur <html> :
        à chaque image du défilement, seule la barre est recalculée, et non toute la page. */
  const fill = bar.firstChild;
  let ticking = false;
  let lastProgress = '';
  const frame = () => {
    ticking = false;
    const vh = window.innerHeight;
    const max = document.documentElement.scrollHeight - vh;
    const p = max > 0 ? Math.min(1, window.scrollY / max).toFixed(4) : '0';
    if (p === lastProgress) return;
    lastProgress = p;
    fill.style.setProperty('--progress', p);
  };
  const request = () => { if (!ticking) { ticking = true; window.requestAnimationFrame(frame); } };
  window.addEventListener('scroll', request, { passive: true });
  window.addEventListener('resize', request);
  request();

  /* 10 bis. Sous le curseur, chaque photo glisse légèrement dans son cadre */
  document.querySelectorAll('.photo-open, .amb-depth').forEach((frame) => {
    let px = 0;
    let py = 0;
    let wait = false;
    frame.addEventListener('pointermove', (e) => {
      if (e.pointerType !== 'mouse' || !finePointer.matches || !motion()) return;
      const r = frame.getBoundingClientRect();
      px = ((e.clientX - r.left) / r.width) * 2 - 1;
      py = ((e.clientY - r.top) / r.height) * 2 - 1;
      if (wait) return;
      wait = true;
      window.requestAnimationFrame(() => {
        wait = false;
        frame.style.setProperty('--px', px.toFixed(3));
        frame.style.setProperty('--py', py.toFixed(3));
      });
    }, { passive: true });
    frame.addEventListener('pointerleave', () => {
      frame.style.setProperty('--px', '0');
      frame.style.setProperty('--py', '0');
    });
  });

  /* 10 ter. Téléphone : galeries en bande que l'on fait glisser au doigt, avec un filet de progression */
  const strips = Array.from(document.querySelectorAll('.home-mosaique, .editorial-gallery:not(.editorial-gallery-single)'));

  const firstPaints = [];
  strips.forEach((strip) => {
    if (strip.querySelectorAll('.live-photo').length < 2) return;
    const track = document.createElement('div');
    track.className = 'amb-strip-progress';
    track.setAttribute('aria-hidden', 'true');
    track.appendChild(document.createElement('span'));
    strip.after(track);
    let wait = false;
    const paint = () => {
      wait = false;
      const max = strip.scrollWidth - strip.clientWidth;
      const seen = max > 0 ? (strip.scrollLeft + strip.clientWidth) / strip.scrollWidth : 1;
      track.style.setProperty('--strip', Math.min(1, seen).toFixed(3));
    };
    strip.addEventListener('scroll', () => {
      if (!wait) { wait = true; window.requestAnimationFrame(paint); }
    }, { passive: true });
    window.addEventListener('resize', paint);
    firstPaints.push(paint);
  });
  // 10/12/2026 (fluidité) : premier tracé de tous les filets en une fois, à l'image suivante (pas de mesure à chaque ajout).
  if (firstPaints.length) window.requestAnimationFrame(() => firstPaints.forEach((paint) => paint()));

  /* 10 quater. Visionneuse au doigt (10/12/2026) : toute la zone de la photo répond, même pendant le chargement.
     Glisser à gauche ou à droite : photo suivante ou précédente. Glisser vers le bas : fermer.
     Un geste court mais vif compte aussi. Deux doigts ou photo agrandie : le navigateur garde la main (zoom). */
  const viewer = document.querySelector('#lightbox');
  const shot = viewer && viewer.querySelector('#lightbox-image');
  const pad = viewer && viewer.querySelector('.lightbox-image-wrap');
  const nextBtn = viewer && viewer.querySelector('#next');
  const prevBtn = viewer && viewer.querySelector('#previous');
  const closeBtn = viewer && viewer.querySelector('#close-lightbox');
  if (shot && pad && nextBtn && prevBtn && closeBtn) {
    const mover = shot.closest('.lightbox-photo-stage') || shot;
    const bars = Array.from(viewer.querySelectorAll('.lightbox-top, .lightbox-bottom'));
    const photos = Array.from(document.querySelectorAll('a[data-photo]'));
    const loaded = new Set();
    let id = null;
    let x0 = 0;
    let y0 = 0;
    let dx = 0;
    let dy = 0;
    let axis = '';
    let arriving = 0;
    let way = 1;
    let trail = [];
    let settleTimer = 0;
    let dragged = false;
    let pending = null; // changement de photo (ou fermeture) en attente, le temps que la photo sorte
    let pendingTimer = 0;
    mover.classList.add('vis-glisse');
    const zoomed = () => Boolean(window.visualViewport) && window.visualViewport.scale > 1.01;
    const paint = (transform, opacity, barOpacity) => {
      mover.style.transform = transform;
      mover.style.opacity = opacity;
      bars.forEach((bar) => { bar.style.opacity = barOpacity; });
    };
    const reset = () => paint('', '', '');
    const settle = () => {
      window.clearTimeout(settleTimer);
      mover.classList.add('is-settling');
      reset();
      settleTimer = window.setTimeout(() => mover.classList.remove('is-settling'), 380);
    };
    const speed = (upTime) => { // pixels par milliseconde, sur les 100 dernières millisecondes du geste
      if (trail.length < 2) return [0, 0];
      const a = trail[0];
      const z = trail[trail.length - 1];
      if (upTime - z.t > 80) return [0, 0]; // le doigt s'est arrêté avant de se lever : pas d'élan
      const dt = Math.max(16, z.t - a.t);
      return [(z.x - a.x) / dt, (z.y - a.y) / dt];
    };
    const flush = () => { // un nouveau geste n'annule jamais le précédent : il l'applique tout de suite
      if (!pending) return;
      window.clearTimeout(pendingTimer);
      const run = pending;
      pending = null;
      run();
    };
    const later = (run) => {
      pending = run;
      pendingTimer = window.setTimeout(flush, 180);
    };
    const abandon = () => {
      const wasDragging = axis !== '';
      id = null;
      axis = '';
      mover.classList.remove('is-dragging');
      if (wasDragging) settle();
    };
    const preloadNeighbour = () => {
      if (photos.length < 2 || (navigator.connection && navigator.connection.saveData)) return;
      const i = photos.findIndex((a) => a.href === shot.src);
      if (i < 0) return;
      const href = photos[(i + way + photos.length) % photos.length].href;
      if (loaded.has(href)) return;
      loaded.add(href);
      const img = new Image();
      img.decoding = 'async';
      img.src = href;
    };
    // Légende plus haute que sa place : elle doit pouvoir défiler au doigt (voir ambiance.css, .is-scrollable).
    const caption = viewer.querySelector('#lightbox-artist');
    const checkCaption = () => {
      if (caption) caption.classList.toggle('is-scrollable', caption.scrollHeight > caption.clientHeight + 1);
    };
    if (caption && 'MutationObserver' in window) {
      new MutationObserver(() => window.requestAnimationFrame(checkCaption)).observe(caption, { childList: true });
    }
    window.addEventListener('resize', checkCaption);
    if (window.visualViewport) {
      window.visualViewport.addEventListener('resize', () => {
        pad.classList.toggle('is-zoomed', zoomed());
        if (zoomed()) abandon();
      });
    }
    nextBtn.addEventListener('click', () => { way = 1; });
    prevBtn.addEventListener('click', () => { way = -1; });
    viewer.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowRight') way = 1;
      else if (e.key === 'ArrowLeft') way = -1;
    });
    // Au doigt, un lien ou la photo ne se « déplace » jamais (glisser-déposer) : le geste reste celui de la visionneuse.
    let lastType = 'mouse';
    pad.addEventListener('dragstart', (e) => { if (lastType !== 'mouse') e.preventDefault(); });
    pad.addEventListener('pointerdown', (e) => {
      lastType = e.pointerType;
      if (e.pointerType === 'mouse') return;
      if (!e.isPrimary) { abandon(); return; } // un deuxième doigt : c'est un pincement
      if (zoomed() || e.target.closest('button, input, select, textarea')) return;
      id = e.pointerId;
      x0 = e.clientX;
      y0 = e.clientY;
      dx = 0;
      dy = 0;
      axis = '';
      trail = [{ t: e.timeStamp, x: e.clientX, y: e.clientY }];
    });
    pad.addEventListener('pointermove', (e) => {
      if (e.pointerId !== id) return;
      const mx = e.clientX - x0;
      const my = e.clientY - y0;
      trail.push({ t: e.timeStamp, x: e.clientX, y: e.clientY });
      while (trail.length > 2 && e.timeStamp - trail[0].t > 100) trail.shift();
      if (!axis) {
        if (Math.max(Math.abs(mx), Math.abs(my)) < 10) return;
        if (Math.abs(mx) >= Math.abs(my)) axis = 'x';
        else if (my > 0) axis = 'y';
        else { id = null; return; } // vers le haut : aucun geste
        flush();
        window.clearTimeout(settleTimer);
        mover.classList.remove('is-settling', 'is-arriving');
        mover.classList.add('is-dragging');
        try { pad.setPointerCapture(id); } catch (err) { /* capture indisponible : le geste continue */ }
      }
      if (axis === 'x') {
        dx = mx;
        paint('translate3d(' + dx.toFixed(1) + 'px,0,0)', String(1 - Math.min(Math.abs(dx) / 700, 0.35)), '');
      } else {
        dy = my > 0 ? my : my / 4; // remonter au-delà du départ résiste
        const p = Math.min(Math.max(dy, 0) / window.innerHeight, 1);
        paint('translate3d(0,' + dy.toFixed(1) + 'px,0) scale(' + (1 - p * 0.25).toFixed(3) + ')', String(1 - Math.min(p * 1.2, 0.6)), String(1 - Math.min(p * 3, 1)));
      }
    });
    const release = (e) => {
      if (e.pointerId !== id) return;
      id = null;
      if (!axis) return;
      const done = axis;
      axis = '';
      dragged = true; // un glissé n'est jamais un appui : le clic qui suivrait (lien de la légende) est annulé
      window.setTimeout(() => { dragged = false; }, 400);
      mover.classList.remove('is-dragging');
      if (e.type === 'pointercancel') { settle(); return; }
      const v = speed(e.timeStamp); // élan : 0,3 px/ms à l'horizontale, 0,4 px/ms vers le bas (fermer demande un geste plus franc)
      const go = done === 'x'
        ? Math.abs(dx) > Math.min(90, window.innerWidth * 0.18) || (Math.abs(dx) > 30 && Math.abs(v[0]) > 0.3 && v[0] * dx > 0)
        : dy > Math.min(120, window.innerHeight * 0.15) || (dy > 50 && v[1] > 0.4);
      if (!go) { settle(); return; }
      window.clearTimeout(settleTimer);
      if (done === 'x') {
        const button = dx < 0 ? nextBtn : prevBtn;
        if (motion()) {
          arriving = dx < 0 ? 1 : -1;
          mover.classList.add('is-settling');
          paint('translate3d(' + (dx < 0 ? '-30%' : '30%') + ',0,0)', '0', '');
          later(() => {
            mover.classList.remove('is-settling');
            reset();
            button.click();
          });
        } else {
          reset();
          button.click();
        }
      } else if (motion()) {
        mover.classList.add('is-settling');
        paint('translate3d(0,40%,0) scale(.8)', '0', '0');
        later(() => closeBtn.click());
      } else {
        closeBtn.click();
      }
    };
    pad.addEventListener('pointerup', release);
    pad.addEventListener('pointercancel', release);
    pad.addEventListener('click', (e) => {
      if (!dragged) return;
      dragged = false;
      e.preventDefault();
      e.stopPropagation();
    }, true);
    shot.addEventListener('load', () => {
      if (arriving && motion()) {
        mover.style.setProperty('--from', String(arriving));
        mover.classList.remove('is-arriving');
        void mover.offsetWidth; // relance l'arrivée
        mover.classList.add('is-arriving');
      }
      arriving = 0;
      checkCaption();
      preloadNeighbour();
    });
    mover.addEventListener('animationend', (e) => { if (e.target === mover) mover.classList.remove('is-arriving'); });
    viewer.addEventListener('close', () => {
      window.clearTimeout(settleTimer);
      window.clearTimeout(pendingTimer);
      pending = null;
      id = null;
      axis = '';
      arriving = 0;
      mover.classList.remove('is-dragging', 'is-settling', 'is-arriving');
      reset();
    });
  }
})();

/* 10 quinquies. Liens du texte (10/12/2026, demande de l'utilisateur) : mis en valeur, et jamais coupés en fin de ligne
   quand ils tiennent sur une ligne. Un « lien du texte » est un lien au milieu d'une phrase : pas un bouton, un menu, une carte
   ni un lien seul dans sa ligne de liste. Le style est dans ambiance.css (gs-lien). Si le lien est plus long que la ligne
   (titres de textes officiels sur les pages légales, très petit écran), il se coupe normalement plutôt que de sortir de l'écran. */
(() => {
  const exclus = 'nav,header,dialog,.editorial-links,.skip,.cookie-banner,#cookie-settings,.cookie-feedback,[role="button"],[class*="btn"],[class*="button"],[class*="bouton"],[class*="cta"]';
  const net = (s) => s.replace(/\s+/g, ' ').trim();
  const liens = [];
  for (const a of document.querySelectorAll('a[href]')) {
    if (a.closest(exclus) || a.querySelector('img,svg,picture,video')) continue;
    const bloc = a.closest('p,li,dd,td,figcaption,blockquote');
    if (!bloc) continue;
    const texteLien = net(a.textContent);
    if (!texteLien || net(bloc.textContent).length <= texteLien.length + 2) continue;
    a.classList.add('gs-lien');
    liens.push([a, bloc]);
  }
  if (!liens.length) return;

  // Couleur lisible : fond clair -> rouge fonctionnel ; accent d'artiste trop pâle sur son fond -> encre du texte, soulignée
  const rgb = (c) => (c.match(/[\d.]+/g) || []).map(Number);
  const lum = (c) => {
    const v = rgb(c).slice(0, 3).map((x) => { x /= 255; return x <= 0.03928 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4); });
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2];
  };
  const fond = (el) => {
    for (let e = el; e; e = e.parentElement) {
      const c = getComputedStyle(e).backgroundColor;
      const v = rgb(c);
      if (v.length >= 3 && (v.length < 4 || v[3] > 0.5)) return c;
    }
    return 'rgb(8, 9, 10)';
  };
  const contraste = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
  // 10/12/2026 (fluidité) : lectures groupées puis écritures groupées (deux recalculs en tout, au lieu d'un par lien),
  // après la fin de tous les scripts de la page (voir apresScripts plus haut).
  const colorer = () => {
    const fonds = liens.map(([, bloc]) => fond(bloc));
    liens.forEach(([a], i) => { if (lum(fonds[i]) > 0.4) a.classList.add('gs-lien--clair'); });
    const pales = liens.filter(([a], i) => contraste(getComputedStyle(a).color, fonds[i]) < 4.5);
    pales.forEach(([a]) => a.classList.add('gs-lien--encre'));
  };

  // Sur une ligne quand il y tient (mesuré à chaque changement de largeur, après le chargement des polices)
  const caler = () => {
    for (const [a] of liens) a.classList.add('gs-lien--entier');
    const trop = liens.filter(([a, bloc]) => {
      const s = getComputedStyle(bloc);
      const dispo = bloc.clientWidth - parseFloat(s.paddingLeft) - parseFloat(s.paddingRight);
      return dispo > 0 && a.getBoundingClientRect().width > dispo + 0.5;
    });
    for (const [a] of trop) a.classList.remove('gs-lien--entier');
  };
  const demarrer = () => {
    colorer();
    caler();
    if (document.fonts && document.fonts.ready) document.fonts.ready.then(caler);
  };
  if (document.readyState === 'complete') demarrer();
  else document.addEventListener('DOMContentLoaded', demarrer, { once: true });
  let largeur = window.innerWidth;
  let attente = 0;
  window.addEventListener('resize', () => {
    if (window.innerWidth === largeur) return;
    largeur = window.innerWidth;
    window.cancelAnimationFrame(attente);
    attente = window.requestAnimationFrame(caler);
  }, { passive: true });
  // Un lien caché dans une question repliée n'a pas de largeur : on remesure quand elle s'ouvre
  document.addEventListener('toggle', caler, true);
})();
