/// Lien entre le site et l'iPhone. Le site n'a pas besoin d'être modifié : son bouton photo ouvre le numériseur d'Apple,
/// qui redresse la page. Si le numériseur n'est pas disponible, le bouton du site fonctionne comme dans Safari.
enum Pont {
    static let debut = """
    (() => {
      if (location.hostname !== 'cgt-daher.fr') return;
      const iphone = window.webkit.messageHandlers.iphone;
      Object.defineProperty(navigator, 'standalone', { value: true });
      window.print = () => iphone.postMessage('imprimer');
      let passe = false;
      document.addEventListener('click', async e => {
        const bouton = e.target.closest?.('#photo57');
        if (!bouton || passe) return;
        e.preventDefault(); e.stopImmediatePropagation();
        let image;
        try { image = await iphone.postMessage('numeriser'); }
        catch (_) { passe = true; bouton.click(); passe = false; return; }
        const champ = document.querySelector('#camera57');
        if (!image || !champ) return;
        const octets = Uint8Array.from(atob(image), c => c.charCodeAt(0)), sac = new DataTransfer();
        sac.items.add(new File([octets], 'fiche.jpg', { type: 'image/jpeg' }));
        champ.files = sac.files;
        champ.dispatchEvent(new Event('change', { bubbles: true }));
      }, true);
    })();
    """
}
