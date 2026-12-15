// Génère les images sources de l'icône et de l'écran de démarrage à partir de Delaty.
// Usage : npx tsx scripts/make-app-assets.tsx && npx capacitor-assets generate --android
import React from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import sharp from 'sharp';
import { Delaty } from '../src/components/Delaty';

const LEMON = '#FFD23F';
const PAPER = '#F3F2F8';

function inner(size: number): string {
  // Le SVG de Delaty sans sa balise racine, pour l'insérer à une position choisie.
  return renderToStaticMarkup(<Delaty size={size} />)
    .replace(/^<svg[^>]*>/, '')
    .replace(/<\/svg>$/, '');
}

function scene(canvas: number, bg: string | null, delatySize: number, dy = 0): string {
  const x = (canvas - delatySize) / 2;
  const y = (canvas - delatySize) / 2 + dy;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${canvas}" height="${canvas}" viewBox="0 0 ${canvas} ${canvas}">
    ${bg ? `<rect width="${canvas}" height="${canvas}" fill="${bg}"/>` : ''}
    <svg x="${x}" y="${y}" width="${delatySize}" height="${delatySize}" viewBox="0 0 170 170">${inner(170)}</svg>
  </svg>`;
}

async function png(svg: string, file: string) {
  await sharp(Buffer.from(svg)).png().toFile(file);
  console.log('écrit', file);
}

await png(scene(1024, LEMON, 760, 20), 'assets/icon-only.png');
// Icône adaptative Android : Delaty dans la zone sûre (66 % centraux).
await png(scene(1024, null, 600, 10), 'assets/icon-foreground.png');
await png(`<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024"><rect width="1024" height="1024" fill="${LEMON}"/></svg>`, 'assets/icon-background.png');
await png(scene(2732, PAPER, 900), 'assets/splash.png');
await png(scene(2732, '#17142A', 900), 'assets/splash-dark.png');
