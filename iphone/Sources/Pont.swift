/// Lien entre le site et l’iPhone, version 1.1. La photo de la fiche passe par l'appareil photo normal : c'est la personne qui déclenche.
enum Pont {
    static let debut = """
    (() => {
      if (location.hostname !== 'cgt-daher.fr') return;
      const iphone = window.webkit.messageHandlers.iphone;
      Object.defineProperty(navigator, 'standalone', { value: true });
      Object.defineProperty(window, 'CGT_APPLI_VERSION', { value: '1.1' });
      document.documentElement.classList.add('plein85');
      window.print = () => iphone.postMessage('imprimer');
    })();
    """
}
