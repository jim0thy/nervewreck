// Pictures. Everything in art/ is pixel art, made by the scripts in /art-source.
// Threats and crew have one picture per light: cold, and red alarm. A threat's picture is four idle frames side by side.
// The page scales them all by --px, so one drawn pixel is always the same number of screen pixels.
const Art = (() => {
  const img = (name, cls = '') => `<img class="${cls}" src="art/${name}.png" alt="" decoding="sync" draggable="false">`;
  const strip = (name, cls = '') => `<i class="${cls}" style="background-image:url(art/${name}.png)"></i>`;
  return {
    threat: id => `<span class="fig ${id}">${strip(id + '-cold')}${strip(id + '-alarm', 'alarm')}</span>`,
    crew: who => img(who + '-cold') + img(who + '-alarm', 'alarm'),
    portrait: who => img(who + '-front', 'portrait'),
    object: id => img('card-' + id.replace('+', ''), 'object'), // a rare card shares its picture
    mini: (id, label) => `<img class="mini" src="art/card-${id.replace('+', '')}.png" alt="${label || ''}" draggable="false">`,
    mark: what => img('mark-' + what, 'mark'),
    room: type => img('map-' + type, 'sign'),
    preload: names => names.map(name => Object.assign(new Image(), { src: `art/${name}.png` })),
  };
})();
