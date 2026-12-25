// Fonction fermée : aucune app ne l'utilise et sa limite d'usage ne marchait pas (elle écrivait
// une colonne qui n'existe pas), donc tout élève connecté pouvait vider le crédit de l'IA.
Deno.serve(() =>
  new Response(JSON.stringify({ error: 'Fonction fermée' }), {
    status: 410,
    headers: { 'Content-Type': 'application/json' },
  })
);
