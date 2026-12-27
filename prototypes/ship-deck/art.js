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
Object.assign(Art, {
  bloom: `<g class="sway"><path class="legs" d="M30 168Q18 150 8 164M46 168Q40 150 26 152M74 168Q84 148 98 154M92 168Q104 152 114 162"/><path d="M58 168C40 160 26 138 32 112 14 108 8 88 20 78 14 60 30 46 44 56 46 40 74 38 78 54 94 46 108 62 100 78 114 88 106 108 90 112 96 138 80 160 62 168z"/><path class="rim" d="M32 112C14 108 8 88 20 78 14 60 30 46 44 56 46 40 74 38 78 54"/><path class="mouth" d="M60 84c-8-10-20-6-18 4 1 7 9 9 14 8-6 6-4 16 4 16s10-10 4-16c6 2 14-1 14-8 1-10-10-14-18-4z"/><g class="eye"><circle cx="31" cy="84" r="3"/><circle cx="90" cy="82" r="3.500"/><circle cx="48" cy="66" r="2.400"/><circle cx="74" cy="64" r="2.800"/><circle cx="46" cy="126" r="2.400"/><circle cx="76" cy="130" r="3"/><circle cx="60" cy="144" r="2"/></g></g>`,
  captain: `<g class="sway"><path d="M30 168c2-34-2-54 4-78 3-12 12-17 20-19-5-6-7-14-6-24h26c1 10-1 18-6 24 8 2 17 7 20 19 6 24 2 44 4 78l-8-6-5 6-6-8-6 8-6-8-6 8-6-8-6 8-6-6z"/><path d="M40 48c0-4 3-6 5-7-6-4-9-9-6-14 6-8 38-8 44 0 3 5 0 10-6 14 2 1 5 3 5 7-10 4-32 4-42 0z"/><path class="rim" d="M39 27c6-8 38-8 44 0M34 90c3-12 12-17 20-19M88 90c-3-12-12-17-20-19M61 74v84"/><path fill="#d8c27a" d="M58 30h6v6h-6zM53 88h4v4h-4zM53 104h4v4h-4zM53 120h4v4h-4zM65 88h4v4h-4zM65 104h4v4h-4zM65 120h4v4h-4z"/><path class="mouth" d="M53 52h16c1 10-3 18-8 18s-9-8-8-18z"/><path class="arms" d="M36 92C14 100 18 122 8 134s2 20-4 30M34 104c-12 10-8 26-16 38s0 16-4 24M86 92c22 8 18 30 28 42s-2 20 4 30M88 104c12 10 8 26 16 38s0 16 4 24"/><path class="eye" d="M55 55l5 2-5 2zM67 55l-5 2 5 2z"/></g>`,
  Engineer: `<svg viewBox="0 0 130 110"><path class="suit" d="M8 110c0-27 10-40 32-45h50c22 5 32 18 32 45z"/><path class="shade" d="M78 65h12c22 5 32 18 32 45H84z"/><path class="suit" d="M38 48c0-10 4-18 8-22h38c4 4 8 12 8 22s-4 17-8 20H46c-4-3-8-10-8-20z"/><path class="hat" d="M30 32c2-16 15-26 35-26s33 10 35 26z"/><path class="shade" d="M74 7c15 2 24 11 26 25H80c0-10-2-18-6-25zM72 32h16c3 5 4 10 4 16 0 10-4 17-8 20H72c5-12 5-24 0-36z"/><path class="plate" d="M36 44h58v7H36zM42 76h46v34H42z"/><path class="lit" d="M31 31C34 16 46 7 64 7M10 98c2-18 11-28 30-32"/><path class="gun" d="M14 110V52c-7-2-10-8-9-16l6 5 5-1 1-7 6 5c2 7-1 12-5 14v58z"/></svg>`,
  Android: `<svg viewBox="0 0 130 110"><path class="suit" d="M12 110l6-34 28-8h38l28 8 6 34z"/><path class="shade" d="M76 68h8l28 8 6 34H82z"/><path class="plate" d="M54 56h22v16H54z"/><path class="suit" d="M42 34c0-17 9-28 23-28s23 11 23 28c0 13-5 21-10 26H52c-5-5-10-13-10-26z"/><path class="shade" d="M70 7c11 2 18 12 18 27 0 13-5 21-10 26h-8c6-14 6-38 0-53z"/><path class="lamp" d="M60 16h10v4H60zM62 24h6v22h-6zM46 84h38v4H46z"/><path class="lit" d="M43 33C44 17 52 7 65 7M18 78l28-9"/></svg>`,
  map: {
    fight: 'M5 3l6 7M12 3l0 8M19 3l-6 7M7 21c-2-6 0-10 5-10s7 4 5 10',
    nest: 'M12 3c-5 0-8 4-8 9 0 3 1 5 3 6v3h10v-3c2-1 3-3 3-6 0-5-3-9-8-9zM8 12h2M14 12h2M10 21v-3M14 21v-3',
    salvage: 'M14 3a5 5 0 00-4 7l-7 7 4 4 7-7a5 5 0 006-6l-3 3-3-1-1-3 3-3z',
    airlock: 'M12 3a9 9 0 100 18 9 9 0 000-18zM12 8a4 4 0 100 8 4 4 0 000-8zM12 3v5M12 16v5M3 12h5M16 12h5',
    signal: 'M12 21V11M12 9a1 1 0 100 2 1 1 0 000-2zM8 14a5 5 0 010-8M16 6a5 5 0 010 8M5 17A9 9 0 015 3M19 3a9 9 0 010 14',
    bridge: 'M4 14c0-2 3-3 8-3s8 1 8 3l-3 3H7zM6 11c-3-3 1-7 6-7s9 4 6 7M12 6v3',
  },
});
Object.assign(Art.icons, {
  turret: 'M5 21l4-7h6l4 7M7 7h8v7H7zM15 9h7M15 12h5M10 7V4h2v3',
  drone: 'M8 10h8v5H8zM8 11L3 7M16 11l5-4M1 6h5M18 6h5M12 15v4M10 19h4',
  vent: 'M3 4h18v16H3zM6 8h12M6 12h12M6 16h12',
  plate: 'M4 4h16v16H4zM7 7v.1M17 7v.1M7 17v.1M17 17v.1M9 12h6',
  over: 'M12 3a9 9 0 109 9M12 12l6-6M15 3h6v6',
  coil: 'M8 21h8M12 21v-4M7 17h10M8 14h8M9 11h6M12 8a2 2 0 100-4 2 2 0 000 4zM5 6L2 4M19 6l3-2M5 9L3 11M19 9l2 2',
  shield: 'M12 3l7 3v6c0 4-3 7-7 9-4-2-7-5-7-9V6zM12 8v8M8 12h8',
  servo: 'M3 10h7l3-3h5a3 3 0 010 10h-5l-3-3H3zM14 7v10',
  rail: 'M2 9h15v6H2zM17 10l5 2-5 2M5 9V6M9 9V6M13 9V6',
  frame: 'M12 3a2 2 0 100 4 2 2 0 000-4zM4 8h16M7 8v6l2 7M17 8v6l-2 7M9 14h6',
  scan: 'M3 8V4h4M17 4h4v4M21 16v4h-4M7 20H3v-4M3 12h18',
  sweep: 'M3 18A13 13 0 0121 18M12 18L5 8M12 18l0-13M12 18l7-10',
  coolant: 'M12 2v20M4 7l16 10M20 7L4 17M9 4l3 3 3-3M9 20l3-3 3 3',
  sentry: 'M5 21l4-7h6l4 7M7 7h8v7H7zM15 8l7-3M15 10h7M15 12l7 3',
  freezer: 'M4 3h16v18H4zM4 9h16M12 11v8M8.500 13l7 4M15.500 13l-7 4M8 5v2',
  bulwark: 'M3 6h18v12H3zM8 6v12M16 6v12M3 12h18',
  drive: 'M4 12a8 8 0 0114-5M20 12a8 8 0 01-14 5M18 3v5h-5M6 21v-5h5M13 8l-3 5h4l-3 4',
  execute: 'M2 10h20v4H2zM5 10V6M9 10V6M13 10V6M17 10V6M5 14v4M9 14v4M13 14v4',
  ice: 'M12 3c4 5 6 8 6 11a6 6 0 01-12 0c0-3 2-6 6-11zM12 11v7M9 13l6 3M15 13l-6 3',
  battery: 'M3 7h15v10H3zM18 10h3v4h-3M11 8l-3 4h4l-2 4',
  quiet: 'M8 3v9l-3 3v3h15c0-3-2-4-5-5l-2-2V3zM5 21h15',
  sleep: 'M3 19V6M3 15h18v4M21 15c0-3-2-4-5-4H9v4M6 11a1 1 0 100 2 1 1 0 000-2z',
  settle: 'M3 8c3-3 6 3 9 0s6 3 9 0M3 14c3-3 6 3 9 0s6 3 9 0M12 17v4M9 19l3 3 3-3',
  wire: 'M3 12h4l2-7 4 14 3-10 2 3h3',
});
