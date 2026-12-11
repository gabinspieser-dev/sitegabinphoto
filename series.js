/* Séries photographiques (24-25/11/2026) — petit script commun, sans bibliothèque.
   1. dévoilement des photos sous la ligne de flottaison (une seule fois) ;
   2. séquences : un cadre fixe dont l'image change au fil du défilement (instants successifs d'un même geste) ;
   3. compteur « 07 / 19 » et rail de progression qui suivent la photo la plus visible ;
   4. scènes : le fond de page prend en douceur les couleurs de la scène en cours (préparées d'avance,
      aucun calcul de couleur pendant le défilement).
   Rien ne bouge si le visiteur a demandé moins d'animations dans son système.
   Sans ce script, tout reste visible et chaque scène garde son propre fond. */
(() => {
  'use strict';
  const root = document.documentElement;
  const reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  const calm = () => reduce.matches;
  root.classList.add('serie-js');
  // 10/12/2026 (fluidité) : mesures après la fin de tous les scripts (« defer ») : une seule mise en page au chargement.
  const apresScripts = (fn) => {
    if (document.readyState === 'complete') fn();
    else document.addEventListener('DOMContentLoaded', fn, { once: true });
  };
  // Dans le cadre du lien privé (claude.ai), une marge d'observation n'est appliquée qu'avec root: document (voir ambiance.js).
  const racineIO = (() => { try { new IntersectionObserver(() => {}, { root: document }); return document; } catch (e) { return null; } })();
  root.classList.toggle('serie-calme', calm());
  if (reduce.addEventListener) reduce.addEventListener('change', () => root.classList.toggle('serie-calme', calm()));
  const scenes = Array.from(document.querySelectorAll('.sc[data-sc]'));
  if (scenes.length) root.classList.add('sc-js');
  const photos = Array.from(document.querySelectorAll('.serie .sc-photo'));
  if (!photos.length || !('IntersectionObserver' in window)) { root.classList.remove('sc-js'); return; }

  /* 1. Dévoilement.
        10/12/2026 (fluidité) : le dévoilement commence juste avant que la photo n'entre à l'écran (15 % d'écran plus bas) et
        seulement quand elle est chargée : l'animation se voit encore pendant l'entrée, mais la photo n'arrive jamais noire.
        Les photos sont demandées d'avance par ambiance.js (section 4) ; au plus 1,5 s d'attente.
        Les positions sont lues toutes ensemble avant de poser les classes (une seule mise en page au chargement). */
  if (!calm()) {
    const fold = window.innerHeight;
    const show = (fig) => {
      fig.classList.add('est-vu');
      fig.classList.remove('est-cache');
    };
    const whenReady = (fig) => {
      const img = fig.querySelector('img');
      if (!img || (img.complete && img.naturalWidth)) { show(fig); return; }
      let done = false;
      const go = () => { if (!done) { done = true; show(fig); } };
      img.addEventListener('load', go, { once: true });
      img.addEventListener('error', go, { once: true });
      window.setTimeout(go, 1500);
    };
    const reveal = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        reveal.unobserve(entry.target);
        whenReady(entry.target);
      });
    }, { root: racineIO, rootMargin: '0px 0px 15% 0px' });
    apresScripts(() => {
      const tops = photos.map((fig) => (fig.closest('.serie-seq-cadre') ? -Infinity : fig.getBoundingClientRect().top));
      photos.forEach((fig, i) => {
        if (tops[i] < fold) return;
        fig.classList.add('est-cache');
        reveal.observe(fig);
      });
    });
    // L'accès aux photos ne dépend jamais de l'animation : à l'impression, tout est montré.
    window.addEventListener('beforeprint', () => photos.forEach((fig) => { fig.classList.remove('est-cache'); fig.classList.add('est-vu'); }));
  }

  /* 2. Séquences */
  const sequences = Array.from(document.querySelectorAll('.serie-plan--sequence'));
  const active = new Set();
  let ticking = false;
  function update() {
    ticking = false;
    if (root.classList.contains('serie-calme')) return;
    // Lectures d'abord, écritures ensuite (10/12/2026)
    const plans = Array.from(active).map((plan) => [plan, plan.getBoundingClientRect()]);
    plans.forEach(([plan, rect]) => {
      const frames = plan.querySelectorAll('.serie-seq-cadre > .sc-photo');
      const marks = plan.querySelectorAll('.serie-seq-reperes li');
      const run = Math.max(1, rect.height - window.innerHeight);
      const p = Math.min(0.999, Math.max(0, -rect.top / run));
      const index = Math.floor(p * frames.length);
      frames.forEach((f, i) => f.classList.toggle('is-actif', i === index));
      marks.forEach((m, i) => m.classList.toggle('is-actif', i === index));
    });
  }
  function onScroll() { if (!ticking) { ticking = true; window.requestAnimationFrame(update); } }
  if (sequences.length) {
    sequences.forEach((plan) => {
      const first = plan.querySelector('.serie-seq-cadre > .sc-photo');
      if (first) first.classList.add('is-actif');
      const marks = plan.querySelector('.serie-seq-reperes li');
      if (marks) marks.classList.add('is-actif');
    });
    const watch = new IntersectionObserver((entries) => {
      entries.forEach((entry) => { if (entry.isIntersecting) active.add(entry.target); else active.delete(entry.target); });
      update();
    });
    sequences.forEach((plan) => watch.observe(plan));
    window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', onScroll, { passive: true });
  }

  /* 3. Compteur et rail */
  const counter = document.querySelector('.serie-compteur');
  const rail = document.querySelector('.sc-rail');
  const railLinks = rail ? Array.from(rail.querySelectorAll('a')) : [];
  /* 10/12/2026 : nombre de repères, pour que le rail tienne dans la hauteur de l'écran (scenes.css) */
  if (rail) rail.style.setProperty('--rail-n', String(railLinks.length || 1));
  if (counter || rail) {
    const total = String(photos.length).padStart(2, '0');
    const opening = document.querySelector('.sc--ouverture');
    const ratios = new Map();
    const seen = new IntersectionObserver((entries) => {
      entries.forEach((entry) => ratios.set(entry.target, entry.intersectionRatio));
      let best = null; let max = 0;
      ratios.forEach((r, el) => {
        if (el.closest('.serie-seq-cadre') && !el.classList.contains('is-actif')) return;
        if (r > max) { max = r; best = el; }
      });
      if (!best || max <= 0.2) return;
      const n = best.querySelector('.serie-num');
      if (n && counter) counter.textContent = `${n.textContent} / ${total}`;
      railLinks.forEach((a) => {
        if (a.getAttribute('href') === `#${best.id}`) a.setAttribute('aria-current', 'true'); else a.removeAttribute('aria-current');
      });
    }, { threshold: [0, 0.2, 0.5, 0.8] });
    photos.forEach((fig) => seen.observe(fig));
    if (opening) {
      new IntersectionObserver((entries) => {
        const away = !entries[0].isIntersecting;
        if (counter) counter.classList.toggle('est-visible', away);
        if (rail) rail.classList.toggle('est-visible', away);
      }).observe(opening);
    }
  }

  /* 4. Scènes : le calque de fond prend les couleurs de la scène qui traverse le milieu de l'écran */
  const layer = document.querySelector('.sc-fond');
  if (layer && scenes.length) {
    const apply = (sc) => {
      /* 10/12/2026 : scène claire = son propre fond (scenes.css) ; le rail des chapitres passe à l'encre sombre */
      document.documentElement.toggleAttribute('data-sc-claire', sc.dataset.encre === 'sombre');
      if (sc.dataset.encre === 'sombre') return;
      const cs = window.getComputedStyle(sc);
      layer.style.setProperty('--fg', cs.getPropertyValue('--g').trim());
      layer.style.setProperty('--fd', cs.getPropertyValue('--d').trim());
      layer.style.setProperty('--fh', cs.getPropertyValue('--h').trim());
      const side = sc.classList.contains('sc--ouverture') ? (sc.dataset.cote === 'gauche' ? 'gauche' : 'droite')
        : sc.classList.contains('sc--asym') ? (sc.dataset.cote === 'droite' ? 'droite' : 'gauche') : 'centre';
      layer.dataset.cote = side;
    };
    apresScripts(() => apply(scenes[0]));
    const band = new IntersectionObserver((entries) => {
      entries.forEach((entry) => { if (entry.isIntersecting) apply(entry.target); });
    }, { root: racineIO, rootMargin: '-48% 0px -48% 0px' });
    scenes.forEach((sc) => band.observe(sc));
  }
})();
