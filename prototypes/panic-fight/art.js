// Placeholder drawings, all inline SVG. Threats stand in a 120 x 170 box with their feet at the bottom.
const Art = {
  stalker: `<g class="sway"><path d="M52 168c2-22-3-38 1-58-9 4-14 13-17 27-3 12-7 20-12 27l-4-2 2 8-5-6-3 5 0-8-5 2c7-8 11-18 14-32 3-16 9-30 19-37-3-10-1-22 6-30-3-14 0-30 10-37 9-3 16 6 15 18 0 9-4 15-9 19 11 6 17 17 18 31 9 9 14 24 15 39 1 11 3 18 8 24l-5-1 1 8-4-5-4 6-1-8-5 4c1-12-3-24-6-34-2-9-5-15-10-18 3 20 0 36 4 58h-9c-3-18-3-32-6-46-4 14-3 28-5 46z"/><path class="rim" d="M50 64c-3-14 0-30 10-37M44 94c-10 7-16 21-19 37M82 92c9 9 14 24 15 39"/><path class="eye" d="M59 41l6 2-6 2zM70 43l5-2 0 4z"/></g>`,
  screamer: `<g class="sway"><path d="M48 168c1-24 0-40 2-56-8 10-10 28-9 46l-5 8-1-9-4 6c-1-26 1-52 14-66 4-5 6-9 6-15-9-8-13-22-11-38 2-18 11-30 22-30 12 0 21 13 22 31 1 16-4 29-13 37 0 7 3 11 7 16 12 15 13 40 11 65l-4-6-2 9-4-8c2-18 0-36-7-46 1 18-1 34 0 56h-7l-3-42-4 42z"/><path class="rim" d="M40 44c2-18 11-30 22-30M45 97c-13 14-15 40-14 66M79 97c12 15 13 40 11 65"/><path class="mouth" d="M53 47c0-9 4-12 9-12s10 3 10 13c0 15-4 27-10 27S53 62 53 47z"/><path class="eye" d="M50 31l7 2-6 3zM75 31l-7 2 6 3z"/><path class="rib" d="M54 106q8 5 17 0M53 115q9 5 18 0M54 124q8 5 16 0"/></g>`,
  crawler: `<g class="sway"><g class="legs"><path d="M44 134Q22 92 8 112T2 168M42 140Q26 112 18 130T14 168M50 144Q36 130 34 146T30 168M76 134Q98 92 112 112T118 168M78 140Q94 112 102 130T106 168M70 144Q84 130 86 146T90 168"/></g><path d="M36 134c0-20 12-32 25-32s24 12 24 32c0 16-10 26-24 26s-25-10-25-26z"/><path class="rim" d="M38 126c3-15 12-24 23-24s20 9 23 23"/><path class="mouth" d="M50 146q11 9 22 0l-3 12-4-6-4 8-4-8-4 6z"/><g class="eye"><circle cx="52" cy="132" r="3"/><circle cx="70" cy="132" r="3"/><circle cx="61" cy="126" r="2.4"/><circle cx="46" cy="125" r="1.7"/><circle cx="76" cy="125" r="1.7"/></g></g>`,

  // The crew, seen from behind in the foreground.
  Marine: `<svg viewBox="0 0 130 110"><path class="suit" d="M4 110c0-28 10-42 34-48l54 0c24 6 34 20 34 48z"/><path class="shade" d="M80 62h12c24 6 34 20 34 48H86z"/><path class="suit" d="M34 40c0-22 13-34 31-34s31 12 31 34c0 14-5 24-12 28H46c-7-4-12-14-12-28z"/><path class="shade" d="M72 7c15 3 24 15 24 33 0 14-5 24-12 28H72c7-14 9-42 0-61z"/><path class="plate" d="M40 46h50v6H40zM40 78h50v32H40z"/><path class="lit" d="M35 34c2-17 13-28 29-28M6 98c2-20 12-32 32-36"/><path class="gun" d="M112 110V34l5-5v-17h4v17l5 5v76z"/></svg>`,
  Medic: `<svg viewBox="0 0 130 110"><path class="suit" d="M14 110c0-24 9-38 30-42h42c21 4 30 18 30 42z"/><path class="shade" d="M76 68h10c21 4 30 18 30 42H80z"/><path class="suit" d="M36 46c0-22 12-36 29-36s29 14 29 36c0 12-4 20-10 24H46c-6-4-10-12-10-24z"/><path class="shade" d="M72 11c13 3 22 16 22 35 0 12-4 20-10 24H74c6-14 6-42-2-59z"/><path class="plate" d="M42 78h46v32H42z"/><path class="cross" d="M61 82h8v8h8v8h-8v8h-8v-8h-8v-8h8z"/><path class="lit" d="M37 40c2-18 12-30 27-30M16 100c2-18 10-29 28-32"/></svg>`,

  corridor: `<svg viewBox="0 0 400 300" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
    <defs><radialGradient id="fog" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#c3ddd2"/><stop offset=".35" stop-color="#6f9a91"/><stop offset="1" stop-color="#3c625d"/></radialGradient></defs>
    <path fill="#1f3b38" d="M0 0h400v300H0z"/><path fill="#2f5551" d="M0 0l120 70v120L0 300zM400 0L280 70v120l120 110z"/><path fill="#1b3431" d="M0 300l120-110h160l120 110z"/>
    <path fill="url(#fog)" d="M120 70h160v120H120z"/><path fill="#2c4e49" d="M172 104h56v86h-56z"/><path fill="#e6f3ea" d="M199 104h2v86h-2z"/>
    <path fill="none" stroke="#0a1615" stroke-width="14" d="M20 304V30l28-22h304l28 22v274"/><path fill="none" stroke="#0e1d1b" stroke-width="10" d="M70 246V56l18-14h224l18 14v190"/><path fill="none" stroke="#132724" stroke-width="7" d="M102 212V70l10-9h176l10 9v142"/>
    <path fill="none" stroke="#33564f" stroke-width="1.5" d="M28 300V34l22-18h300l22 18v266M76 246V59l14-11h220l14 11v187"/>
    <path stroke="#3c6a62" stroke-width="2" d="M200 190v110M160 190L90 300M240 190l70 110M112 200h176M88 222h224M52 254h296"/>
    <path fill="#dff0e4" d="M176 52h48l8-8h-64zM150 26h100l14-14H136z" opacity=".75"/>
    <path fill="none" stroke="#0a1615" stroke-width="5" d="M0 60l112 26M0 78l112 20M400 66l-112 24"/></svg>`,

  // Card pictures, 24 x 24.
  icons: {
    burst: 'M3 9h9l3 3-3 3H3zM18 6l3-2M19 12h3M18 18l3 2',
    shotgun: 'M8 21V9a4 4 0 018 0v12zM8 16h8M12 2v1M5 4l1 1M19 4l-1 1',
    flare: 'M12 22v-9M9 13h6M12 10c-3-2-2-5 0-8 2 3 3 6 0 8zM4 6l2 2M20 6l-2 2M3 13h2M19 13h2',
    butt: 'M3 7l9 3 9-3v7l-7 1-3 6-4-1 2-7-6-2z',
    breach: 'M5 8h14v12H5zM9 8V5h6v3M12 5V2M5 13h14M9 17h6',
    brace: 'M12 2l8 3v7c0 5-3 8-8 10-5-2-8-5-8-10V5z',
    sedate: 'M14 3l7 7M17 6l-9 9-3-3 9-9M8 15l-2 2-3-3M5 17l-3 4M11 9l3 3',
    adren: 'M13 2L5 13h6l-1 9 9-12h-6z',
    dress: 'M9 3h6v6h6v6h-6v6H9v-6H3V9h6z',
    breath: 'M3 9h11a3 3 0 10-3-3M3 13h15a3 3 0 11-3 3M3 17h7a2 2 0 11-2 2',
    rivet: 'M3 7h13v5H9v8H4v-8H3zM16 8h5v3h-5',
    pulse: 'M2 12h5l2-6 4 12 3-8 1 2h5',
    steady: 'M12 2v5M12 17v5M2 12h5M17 12h5M12 7a5 5 0 100 10 5 5 0 000-10zM12 11v2',
    fireball: 'M12 22c-5 0-7-3-7-7 0-5 5-6 4-13 5 2 6 6 6 8 1-1 1-2 1-3 2 2 3 5 3 8 0 4-2 7-7 7zM12 22c-2-1-3-4 0-7 3 3 2 6 0 7',
    berserk: 'M4 20L20 4M9 21L21 9M3 15L15 3M4 4l3 3M17 17l3 3',
    digin: 'M12 2l8 3v7c0 5-3 8-8 10-5-2-8-5-8-10V5zM7 11h10M8 15h8M7 7h10',
    stabil: 'M12 21C6 16 3 13 3 8a4.500 4.500 0 019-1 4.500 4.500 0 019 1c0 5-3 8-9 13zM6 11h3l2-3 2 6 2-3h3',
    close: 'M6 11V6a2 2 0 014 0V5a2 2 0 014 0v1a2 2 0 014 0v7c0 5-2 8-6 8s-7-3-8-7l-1-3a2 2 0 013-1z',
    redline: 'M3 18a9 9 0 1118 0M12 18l6-7M3 21h18M6 11l1 1M12 6v2',
    tags: 'M7 3l5 7M17 3l-5 7M9 10h6v10a1 1 0 01-1 1h-4a1 1 0 01-1-1zM11 14h2M11 17h2',
    wind: 'M9 6h6v15H9zM10 3h4v3h-4zM4 10v6M20 10v6M12 10v6M9.500 13h5',
    exhale: 'M2 9h8a3 3 0 10-3-3M2 14h15a3 3 0 11-3 4M20 5v6M17 8h6',
    skin: 'M12 3l7 3v6c0 4-3 7-7 9-4-2-7-5-7-9V6zM12 7l3.500 1.500V12c0 2-1.500 3.500-3.500 5-2-1.500-3.500-3-3.500-5V8.500z',
  },
};
