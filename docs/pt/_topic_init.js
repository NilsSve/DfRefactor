

$(function() {
    // Create the app
    var app = new Hnd.App({
      searchEngineMinChars: 3,
      searchEngineAccentInsensitive: false
    });
    // Update translations
    hnd_ut(app);
    // Instanciate imageMapResizer
    imageMapResize();
    // Custom JS
    try{
// The language link at the top of every page, and the automatic choice of language on the English front page.
// This text is the "Custom JavaScript" of the HTML build in BOTH help projects (Help\DFRefactor.hnd and
// Help\pt\DFRefactor.hnd). HelpNDoc writes it into _topic_init.js at each build. Change it in all three places.
(function () {
  var KEY = 'dfrefactor-help-language';
  var isPt = /^pt/i.test(document.documentElement.lang);
  var folder = isPt ? '../' : 'pt/';
  var saved = null;
  try { saved = localStorage.getItem(KEY); } catch (e) { }

  // DFRefactor names its Help language setting in the address, ?lang=en or ?lang=pt: that is the choice from now on.
  var asked = /[?&]lang=(en|pt)\b/i.exec(location.search);
  if (asked) {
    saved = asked[1].toLowerCase();
    try { localStorage.setItem(KEY, saved); } catch (e) { }
  }

  // The front page only: the reader's own choice, or else the first of the browser's languages that the help has.
  if (!isPt && /\/(index\.html)?$/i.test(location.pathname)) {
    var wanted = saved;
    var languages = navigator.languages || [navigator.language || ''];
    for (var i = 0; i < languages.length && !wanted; i++) {
      var found = /^(en|pt)\b/i.exec(languages[i]);
      if (found) { wanted = found[1].toLowerCase(); }
    }
    if (wanted === 'pt') { location.replace('pt/index.html' + location.hash); return; }
  }

  // The same page in the other language. Read at the click: the help changes page without loading a new one.
  function otherPage() {
    return folder + (location.pathname.split('/').pop() || 'index.html');
  }
  var link = document.createElement('a');
  link.id = 'language-link';
  link.lang = isPt ? 'en' : 'pt';
  link.textContent = isPt ? 'English' : 'Portugu\u00eas';
  link.title = isPt ? 'Show this page in English' : 'Mostrar esta p\u00e1gina em portugu\u00eas';
  link.href = otherPage();
  link.style.cssText = 'position:absolute;right:16px;top:50%;transform:translateY(-50%);padding:4px 12px;' +
    'border:1px solid #84827a;border-radius:4px;background:#2c2b29;color:#eceae1;font-size:14px;text-decoration:none;z-index:2';
  link.addEventListener('click', function (event) {
    var page = otherPage();
    try { localStorage.setItem(KEY, link.lang); } catch (e) { }
    link.href = page;
    if (event.ctrlKey || event.shiftKey || event.metaKey || !window.fetch || location.protocol === 'file:') { return; }
    // A page the other language does not have: its front page.
    event.preventDefault();
    fetch(page, { method: 'HEAD' }).then(function (answer) {
      location.href = answer.ok ? page : folder + 'index.html';
    }, function () { location.href = page; });
  });
  // The page's title and logo keep clear of the link.
  var header = document.querySelector('header');
  header.style.paddingRight = '110px';
  header.appendChild(link);
})();
}catch(e){console.warn("Exception in custom JavaScript Code:", e);}
    // Boot the app
    app.Boot();
});