// Couche tactile (10/12/2026) : le site se manie au doigt comme une application.
// Aucun effet n'est simulé à la souris : tout part d'un vrai toucher (pointerType « touch » ou « pen »).
// Mouvement réduit demandé par l'appareil : pas d'enfoncement ni d'onde ; la barre du pouce se range sans glisser (CSS).
'use strict';
(() => {
  const reduit = window.matchMedia('(prefers-reduced-motion: reduce)');
  const auDoigt = (e) => e.pointerType === 'touch' || e.pointerType === 'pen';
  let dernierToucher = 0;

  /* 1. Barre du pouce : rangée quand on descend pour lire, de retour dès qu'on remonte, toujours là en haut et en bas de page */
  const dock = document.querySelector('.dock');
  if (dock) {
    let dernier = window.scrollY;
    let attente = false;
    const majDock = () => {
      attente = false;
      const y = window.scrollY;
      const d = y - dernier;
      const bas = window.innerHeight + y >= document.documentElement.scrollHeight - 80;
      if (y < 120 || bas || d < -8 || dock.contains(document.activeElement)) dock.classList.remove('dock--range');
      else if (d > 8) dock.classList.add('dock--range');
      if (Math.abs(d) > 8 || y < 120 || bas) dernier = y;
    };
    window.addEventListener('scroll', () => {
      if (!attente) { attente = true; window.requestAnimationFrame(majDock); }
    }, { passive: true });
    dock.addEventListener('focusin', () => dock.classList.remove('dock--range'));
  }

  /* 2. Appui : la carte ou le bouton s'enfonce sous le doigt et remonte quand on le lève (ou quand on se met à faire défiler) */
  const CIBLES = '.dock-lien,.mn-page,.mn-rs,.mn-series-lien,.mn-une,.kq-lien,.kq-som-item a,.actu-cta,.actu-photos,.live-button,.editorial-links>a,.photo-open,.contact-ways a,.thanks-roster a,.social-card,.related-services>a,.serie-carte,summary';
  let appui = null;
  // 10/12/2026 : l'élément enfoncé et sa place avant l'enfoncement (voir « 2 bis »)
  let appuiEl = null;
  let appuiBoite = null;
  let appuiFin = 0;
  const relacher = () => {
    if (!appui) return;
    const anim = appui;
    appui = null;
    anim.onfinish = () => anim.cancel();
    anim.reverse();
  };
  window.addEventListener('pointerdown', (e) => {
    if (!auDoigt(e) || !(e.target instanceof Element)) return;
    dernierToucher = Date.now();
    // Le geste du pictogramme (menu et barre du pouce) se joue une fois sous le doigt
    const geste = e.target.closest('.dock-lien,.mn-page');
    if (geste) {
      geste.classList.remove('dk-geste');
      void geste.offsetWidth;
      geste.classList.add('dk-geste');
      window.setTimeout(() => geste.classList.remove('dk-geste'), 1100);
    }
    if (reduit.matches) return;
    const el = e.target.closest(CIBLES);
    if (!el || typeof el.animate !== 'function') return;
    relacher();
    appuiBoite = el.getBoundingClientRect();
    appuiEl = el;
    appuiFin = 0;
    const grand = appuiBoite.width > 300;
    appui = el.animate([{ scale: '1' }, { scale: grand ? '0.985' : '0.955' }], { duration: 120, easing: 'cubic-bezier(.2,.7,.2,1)', fill: 'forwards' });
  }, { passive: true });
  window.addEventListener('pointerup', (e) => { if (auDoigt(e)) appuiFin = Date.now(); relacher(); }, { passive: true });
  window.addEventListener('pointercancel', () => { appuiEl = null; relacher(); }, { passive: true });

  /* 2 bis. Un appui commencé sur un bouton l'ouvre toujours (10/12/2026).
     En s'enfonçant, le bouton rétrécit un peu : un doigt posé près de son bord se retrouvait alors à côté au moment
     de le lever, et le navigateur envoyait le « clic » au bloc voisin. Le bouton réagissait sans ouvrir la page.
     Si le clic tombe ainsi dans la place que le bouton occupait avant de s'enfoncer, il lui est rendu. */
  window.addEventListener('click', (e) => {
    const el = appuiEl;
    appuiEl = null;
    if (!el || !appuiBoite || !e.isTrusted || !appuiFin || Date.now() - appuiFin > 600) return;
    if (!(e.target instanceof Node) || el.contains(e.target) || !e.target.contains(el)) return;
    const b = appuiBoite;
    if (e.clientX < b.left || e.clientX > b.right || e.clientY < b.top || e.clientY > b.bottom) return;
    e.preventDefault();
    e.stopImmediatePropagation();
    el.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, composed: true, view: window, clientX: e.clientX, clientY: e.clientY, screenX: e.screenX, screenY: e.screenY, detail: 1 }));
  }, true);

  /* 3. L'onde : un cercle s'ouvre sous le doigt quand un lien ou un bouton est touché (une fois, sans rien bloquer) */
  document.addEventListener('click', (e) => {
    if (reduit.matches || Date.now() - dernierToucher > 900 || !(e.target instanceof Element)) return;
    if (!e.target.closest('a[href],button,summary,[role="button"],label')) return;
    const onde = document.createElement('span');
    onde.className = 'tt-onde';
    onde.setAttribute('aria-hidden', 'true');
    onde.style.left = e.clientX + 'px';
    onde.style.top = e.clientY + 'px';
    // 10/12/2026 : la couleur d'ambiance du moment est portée par la barre de lecture (ambiance.js), plus par <html>
    const barre = document.querySelector('.amb-progress span');
    const teinte = barre && barre.style.getPropertyValue('--amb-tone');
    if (teinte) onde.style.setProperty('--amb-tone', teinte);
    document.body.appendChild(onde);
    const anim = onde.animate([{ opacity: 0.9, transform: 'scale(.35)' }, { opacity: 0, transform: 'scale(1.3)' }], { duration: 480, easing: 'cubic-bezier(.2,.7,.2,1)' });
    anim.onfinish = () => onde.remove();
    anim.oncancel = () => onde.remove();
  }, true);

  /* 4. Ouvert depuis l'écran d'accueil (mode application) : pas de bouton « précédent » du navigateur, on en ajoute un */
  const appli = window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
  const entete = document.querySelector('.site-header');
  if (appli && entete && window.history.length > 1 && !entete.querySelector('.tt-retour')) {
    const retour = document.createElement('button');
    retour.type = 'button';
    retour.className = 'tt-retour';
    retour.setAttribute('aria-label', 'Revenir à la page précédente');
    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    svg.setAttribute('viewBox', '0 0 22 22');
    svg.setAttribute('aria-hidden', 'true');
    svg.setAttribute('focusable', 'false');
    const trait = document.createElementNS('http://www.w3.org/2000/svg', 'path');
    trait.setAttribute('d', 'M13.5 4.5 7 11l6.5 6.5');
    svg.appendChild(trait);
    retour.appendChild(svg);
    retour.addEventListener('click', () => window.history.back());
    entete.prepend(retour);
  }
})();
