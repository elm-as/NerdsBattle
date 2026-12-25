import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';

export const CONTACT_EMAIL = 'elmastresoroulobo@gmail.com';
const UPDATED_AT = '25 décembre 2026';

export const Section: React.FC<{ id?: string; title: string; children: React.ReactNode }> = ({ id, title, children }) => (
  <section id={id} className="space-y-2.5 scroll-mt-6">
    <h2 className="font-display font-extrabold text-xl text-ink">{title}</h2>
    <div className="space-y-2.5 text-[15px] text-ink leading-relaxed">{children}</div>
  </section>
);

export const List: React.FC<{ items: React.ReactNode[] }> = ({ items }) => (
  <ul className="space-y-1.5 pl-5 list-disc marker:text-brand">
    {items.map((item, i) => (
      <li key={i}>{item}</li>
    ))}
  </ul>
);

/** Politique de confidentialité, publique (exigée par Google Play). */
export const PrivacyPage: React.FC = () => (
  <article className="max-w-2xl mx-auto space-y-7 pb-6">
    <div className="space-y-3">
      <Link to="/profile" className="h-11 px-4 -ml-1 rounded-full bg-white inline-flex items-center gap-2 text-sm font-semibold">
        <ArrowLeft className="w-4 h-4" aria-hidden /> Retour
      </Link>
      <h1 className="font-display font-extrabold text-3xl leading-tight">Politique de confidentialité</h1>
      <p className="text-sm text-muted">Dernière mise à jour : {UPDATED_AT}</p>
    </div>

    <Section title="En bref">
      <List
        items={[
          'NerdsBattle est une app de révision par duels pour les collégiens et lycéens.',
          'On collecte seulement ce qu’il faut pour faire marcher l’app : ton compte, ta classe et tes résultats.',
          'Dans l’app Android, une publicité peut s’afficher entre deux duels (jamais avec le pass). Le site n’en affiche pas. On ne vend jamais tes données.',
          'Tu peux supprimer ton compte et toutes tes données à tout moment, depuis l’app.',
        ]}
      />
    </Section>

    <Section title="Qui est responsable">
      <p>
        NerdsBattle est édité par Elmas Trésor Oulobo, à Abidjan (Côte d’Ivoire). Pour toute question sur tes données,
        écris à <a className="text-brand font-semibold underline" href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a>.
      </p>
    </Section>

    <Section title="Les données que l’on collecte">
      <p><b>Sans compte (mode invité)</b>, tout reste sur ton téléphone : rien n’est envoyé à nos serveurs, sauf le chargement des cours et du classement, et les défis reçus par lien.</p>
      <p><b>Si tu relèves un défi par lien sans compte</b>, on enregistre le prénom que tu écris, tes réponses et ton score. Toute personne qui a le lien voit ce prénom et ce score. Le prénom est effacé automatiquement au plus tôt 60 jours après ta partie. Tu peux écrire un pseudo.</p>
      <p><b>Avec un compte</b>, on enregistre :</p>
      <List
        items={[
          <><b>Ton compte</b> : adresse e-mail, prénom ou pseudo, et mot de passe chiffré (ou ton identité Google si tu te connectes avec Google).</>,
          <><b>Ton profil scolaire</b> : classe, série, matières choisies et, si tu le donnes, ton établissement.</>,
          <><b>Ton avatar</b> : le blason choisi ou la photo que tu importes.</>,
          <><b>Ta progression</b> : réponses aux quiz, scores, Elo, XP, séries, missions et historique des duels.</>,
          <><b>Ta vie sociale dans l’app</b> : amis, demandes d’amis, défis, joueurs bloqués et ta dernière connexion (pour afficher « en ligne » à tes amis).</>,
          <><b>La sécurité des duels</b> : temps de réponse et signes de triche (changement d’onglet, copier-coller), pour garder un classement juste.</>,
          <><b>Le pass sans publicité</b> : montant, état du paiement et référence de transaction. Tes numéros de carte ou de Mobile Money ne passent jamais par nous.</>,
        ]}
      />
    </Section>

    <Section title="Pourquoi on les utilise">
      <List
        items={[
          'Faire fonctionner ton compte, tes duels et ta progression.',
          'Te proposer des questions de ta classe et des adversaires de ton niveau.',
          'Afficher les classements entre élèves et entre lycées.',
          'Détecter la triche et protéger l’équité des duels.',
          'Activer le pass après ton paiement.',
        ]}
      />
      <p>On n’utilise pas d’outil de mesure d’audience et on ne vend aucune donnée. Les publicités de l’app Android sont fournies par Google AdMob (voir plus bas).</p>
    </Section>

    <Section title="Ce que les autres élèves voient">
      <p>
        Ton prénom ou pseudo, ton avatar, ta classe, ton établissement, ton Elo et ton rang apparaissent dans les classements
        et dans la recherche d’amis. Ton e-mail n’est jamais visible.
      </p>
    </Section>

    <Section title="Avec qui on les partage">
      <p>Seulement avec les services qui font tourner l’app, chacun pour sa tâche :</p>
      <List
        items={[
          <><b>Supabase</b> : hébergement de la base de données, des comptes et des photos.</>,
          <><b>Netlify</b> : hébergement du site.</>,
          <><b>SasPay</b> : traitement du paiement du pass (Mobile Money ou carte).</>,
          <><b>Google</b> : seulement si tu choisis « Continuer avec Google ».</>,
          <><b>Google AdMob</b> : publicités dans l’app Android, au plus une tous les 3 duels. Comme l’app est utilisée par des collégiens, les pubs sont déclarées « destinées aux enfants » : elles ne sont pas personnalisées, se limitent à un contenu tous publics, et l’identifiant publicitaire du téléphone n’est jamais lu. AdMob reçoit seulement des informations techniques (modèle, langue, adresse IP) pour afficher les pubs et mesurer leur diffusion. Le pass supprime toutes les pubs.</>,
        ]}
      />
      <p>Ces services peuvent stocker les données hors de Côte d’Ivoire. Ils sont tenus de les protéger et ne peuvent pas s’en servir pour leur propre compte.</p>
    </Section>

    <Section title="Combien de temps on les garde">
      <p>
        Tant que ton compte existe. Quand tu le supprimes, tout est effacé immédiatement. Seuls les signalements de triche
        sont gardés, sans aucun lien avec toi, pour améliorer la détection.
      </p>
    </Section>

    <Section title="Si tu as moins de 15 ans">
      <p>
        Demande à un parent ou à ton tuteur de lire cette page avec toi avant de créer un compte. Un parent peut nous
        écrire à tout moment pour consulter ou supprimer les données de son enfant.
      </p>
    </Section>

    <Section title="Tes droits">
      <p>
        Tu peux consulter, corriger ou supprimer tes données, et t’opposer à leur utilisation. La plupart se règlent
        directement dans l’app (Profil). Pour le reste, écris-nous : on répond sous 30 jours. Tu peux aussi saisir
        l’ARTCI, l’autorité ivoirienne de protection des données personnelles.
      </p>
    </Section>

    <Section id="suppression" title="Supprimer ton compte">
      <p><b>Dans l’app</b> : Profil, puis « Supprimer mon compte », puis « Supprimer définitivement ».</p>
      <p>
        <b>Sans accès à l’app</b> : écris à <a className="text-brand font-semibold underline" href={`mailto:${CONTACT_EMAIL}?subject=Suppression%20de%20compte`}>{CONTACT_EMAIL}</a> depuis
        l’adresse de ton compte, avec l’objet « Suppression de compte ». On efface tout sous 7 jours.
      </p>
      <p>
        Sont effacés : ton compte, ton profil, ta photo, ta progression, tes amis, tes défis et tes commandes. Le pass
        acheté est perdu.
      </p>
    </Section>

    <Section title="Sécurité">
      <p>
        Les échanges avec nos serveurs sont chiffrés (HTTPS). Chaque élève n’accède qu’à ses propres données privées,
        et les résultats des duels sont vérifiés par le serveur.
      </p>
    </Section>

    <Section title="Changements">
      <p>Si cette politique change, la date en haut de la page est mise à jour.</p>
      <p>
        Voir aussi les{' '}
        <Link to="/conditions" className="text-brand font-semibold underline">conditions d’utilisation</Link>.
      </p>
    </Section>
  </article>
);
