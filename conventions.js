/* Conventions (09/12/2026) — petit script des pages Conventions, sans bibliothèque, après series.js.
   1. entrée de chaque chapitre : une petite animation propre à son thème, une seule fois, quand le titre arrive à l'écran
      (projecteurs, case de manga, écran d'arcade, fenêtre de jeu de rôle, ciel étoilé, salle des dédicaces) ;
   2. photos : sous la souris, la photo s'incline légèrement vers le pointeur et son ombre de couleur suit (souris seulement) ;
   3. sommaire « choix du niveau » : l'aperçu garde le dernier chapitre survolé ; flèches haut et bas pour changer de ligne ;
   4. compteur et rail des photos : visibles une fois la couverture passée (series.js les règle sur l'ouverture des artistes).
   Rien ne bouge si le visiteur a demandé moins d'animations dans son système. Sans ce script, tout reste visible. */
(() => {
  'use strict';
  const root = document.documentElement;
  const calme = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const souris = window.matchMedia('(hover: hover) and (pointer: fine)').matches;
  const io = 'IntersectionObserver' in window;
  root.classList.add('cv-js');

  /* 1. Entrées de chapitre (une seule fois) */
  const entrees = Array.from(document.querySelectorAll('.cv-ct, .cv-affiche, .cv-inv-tete, .cv-som-cadre, .cv-carte'));
  if (!calme && io && entrees.length) {
    root.classList.add('cv-anim');
    const vu = new IntersectionObserver((liste) => {
      liste.forEach((e) => {
        if (!e.isIntersecting) return;
        e.target.classList.add('cv-vu');
        vu.unobserve(e.target);
      });
    }, { threshold: 0.3 });
    entrees.forEach((el) => vu.observe(el));
    // À l'impression, tout est montré dans son état final
    window.addEventListener('beforeprint', () => entrees.forEach((el) => el.classList.add('cv-vu')));
  }

  /* 2. Photos qui s'inclinent sous la souris */
  if (souris && !calme) {
    let cible = null; let px = 0; let py = 0; let image = 0;
    const peindre = () => {
      image = 0;
      if (!cible) return;
      const r = cible.getBoundingClientRect();
      if (!r.width || !r.height) return;
      const k = Math.min(1, 560 / r.width);   // les très grandes photos bougent moins
      const tx = Math.max(-1, Math.min(1, ((px - r.left) / r.width) * 2 - 1)) * k;
      const ty = Math.max(-1, Math.min(1, ((py - r.top) / r.height) * 2 - 1)) * k;
      cible.style.setProperty('--tx', tx.toFixed(3));
      cible.style.setProperty('--ty', ty.toFixed(3));
    };
    const lacher = () => {
      if (!cible) return;
      cible.classList.remove('cv-penche');
      cible.style.removeProperty('--tx');
      cible.style.removeProperty('--ty');
      cible = null;
    };
    document.addEventListener('pointermove', (e) => {
      if (e.pointerType !== 'mouse') return;
      const el = e.target instanceof Element ? e.target.closest('.serie--convention .photo-open, .cv-carte-couv') : null;
      if (el !== cible) { lacher(); if (el) { cible = el; cible.classList.add('cv-penche'); } }
      if (!cible) return;
      px = e.clientX; py = e.clientY;
      if (!image) image = window.requestAnimationFrame(peindre);
    }, { passive: true });
    document.addEventListener('pointerout', (e) => { if (!e.relatedTarget) lacher(); });
    window.addEventListener('scroll', lacher, { passive: true });
    window.addEventListener('blur', lacher);
  }

  /* 3. Sommaire : l'aperçu suit le dernier chapitre survolé ou atteint au clavier */
  const som = document.querySelector('.cv-som');
  if (som) {
    const liens = Array.from(som.querySelectorAll('.cv-som-lien'));
    const choisir = (a) => {
      const li = a.closest('.cv-som-item');
      if (!li || li.classList.contains('est-actif')) return;
      som.querySelectorAll('.cv-som-item.est-actif').forEach((x) => x.classList.remove('est-actif'));
      li.classList.add('est-actif');
    };
    liens.forEach((a, n) => {
      a.addEventListener('pointerenter', () => choisir(a));
      a.addEventListener('focus', () => choisir(a));
      a.addEventListener('keydown', (e) => {
        if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return;
        const suivant = liens[n + (e.key === 'ArrowDown' ? 1 : -1)];
        if (!suivant) return;
        e.preventDefault();
        suivant.focus();
      });
    });
  }

  /* 4. Compteur et rail : visibles une fois la couverture passée */
  const couv = document.querySelector('.sc--couverture');
  const compteur = document.querySelector('.serie-compteur');
  const rail = document.querySelector('.sc-rail');
  if (couv && io && (compteur || rail)) {
    new IntersectionObserver((liste) => {
      const loin = !liste[0].isIntersecting;
      if (compteur) compteur.classList.toggle('est-visible', loin);
      if (rail) rail.classList.toggle('est-visible', loin);
    }).observe(couv);
  }
})();
