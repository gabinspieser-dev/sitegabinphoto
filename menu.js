// Ne pas ajouter defer : ce script doit s'exécuter avant l'affichage du header, comme l'ancien script inline.
'use strict';
(() => {
  const header = document.querySelector('.site-header');
  if (!header) return;
  const button = header.querySelector('[data-nav-toggle]');
  const navigation = header.querySelector('.main-nav');
  if (!button || !navigation || button.getAttribute('aria-controls') !== navigation.id) return;

  // Menu compact (bouton « Menu ») jusqu'à 1199 px : en dessous, les liens ne tiennent plus sur une ligne (25/11/2026).
  const phone = window.matchMedia('(max-width: 1199px)');
  const label = button.querySelector('.nav-toggle-label');
  const icon = button.querySelector('.nav-toggle-icon');
  let open = false;

  function setOpen(next, returnFocus = false) {
    open = phone.matches && next;
    button.setAttribute('aria-expanded', String(open));
    button.setAttribute('aria-label', open ? 'Fermer le menu' : 'Ouvrir le menu');
    if (label) label.textContent = open ? 'Fermer' : 'Menu';
    if (icon) icon.textContent = open ? 'x' : '=';
    navigation.hidden = phone.matches && !open;
    if (returnFocus && phone.matches) button.focus();
  }

  // Sans cette amélioration, tous les liens de navigation restent accessibles.
  header.classList.add('nav-enhanced');
  setOpen(false);
  button.addEventListener('click', () => setOpen(!open));
  navigation.addEventListener('click', (event) => {
    if (event.target instanceof Element && event.target.closest('a')) setOpen(false);
  });
  // Aperçu de la dernière série sous « Séries » (09/12/2026) : il s'ouvre au survol ou au clavier,
  // et la touche Échap le ferme sans bouger la souris ni le focus. Il revient quand on quitte puis retrouve le bouton.
  const series = navigation.querySelector('.mn-series');
  if (series) {
    const reset = () => series.classList.remove('mn-apercu-ferme');
    series.addEventListener('mouseleave', reset);
    series.addEventListener('focusout', (event) => {
      if (!(event.relatedTarget instanceof Node && series.contains(event.relatedTarget))) reset();
    });
  }
  document.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape') return;
    if (open) {
      event.preventDefault();
      setOpen(false, true);
    } else if (series && !phone.matches && (series.matches(':hover') || series.contains(document.activeElement))) {
      series.classList.add('mn-apercu-ferme');
    }
  });
  document.addEventListener('click', (event) => {
    if (open && event.target instanceof Node && !header.contains(event.target)) setOpen(false);
  });
  phone.addEventListener('change', () => {
    const focusedLink = navigation.contains(document.activeElement);
    setOpen(false, focusedLink);
  });
})();
