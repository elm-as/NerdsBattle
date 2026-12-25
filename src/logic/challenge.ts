/** Défi par lien : adresse, message à envoyer et lecture d'un code. Aucune dépendance au navigateur. */

/** Mêmes caractères que la base : ni I, L, O, 0 ni 1, faciles à confondre. */
const CODE_PATTERN = /^[A-HJKMNP-Z2-9]{6}$/;

/** Accepte un code tapé à la main (« abc 234 ») ou le lien entier collé ; `null` si rien d'exploitable. */
export function parseChallengeCode(input: string): string | null {
  const fromLink = /\/defi\/([^/?#\s]+)/i.exec(input)?.[1];
  const code = (fromLink ?? input).replace(/[\s-]/g, '').toUpperCase();
  return CODE_PATTERN.test(code) ? code : null;
}

export function challengeUrl(origin: string, code: string): string {
  return `${origin.replace(/\/$/, '')}/defi/${code}`;
}

export function challengeMessage(params: {
  subject: string;
  score: number;
  total: number;
  url: string;
  /** Renseigné quand c'est un ami qui partage après avoir joué. */
  rival?: { name: string; score: number };
}): string {
  const { subject, score, total, url, rival } = params;
  if (!rival) {
    return `Je te défie en ${subject} sur NerdsBattle. J'ai fait ${score}/${total}, tu fais mieux ? ${url}`;
  }
  const result =
    score > rival.score
      ? `J'ai battu ${rival.name} ${score} à ${rival.score}`
      : score === rival.score
      ? `J'ai fait égalité avec ${rival.name}, ${score} partout`
      : `J'ai fait ${score}/${total}, ${rival.name} fait ${rival.score}`;
  return `${result} en ${subject} sur NerdsBattle. Et toi ? ${url}`;
}

export function whatsappUrl(message: string): string {
  return `https://wa.me/?text=${encodeURIComponent(message)}`;
}
