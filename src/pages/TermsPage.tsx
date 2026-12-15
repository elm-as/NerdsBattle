import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { CONTACT_EMAIL, List, Section } from './PrivacyPage';

const UPDATED_AT = '15 décembre 2026';

/** Conditions d'utilisation, publiques (liées depuis la fiche Google Play). */
export const TermsPage: React.FC = () => (
  <article className="max-w-2xl mx-auto space-y-7 pb-6">
    <div className="space-y-3">
      <Link to="/profile" className="h-11 px-4 -ml-1 rounded-full bg-white inline-flex items-center gap-2 text-sm font-semibold">
        <ArrowLeft className="w-4 h-4" aria-hidden /> Retour
      </Link>
      <h1 className="font-display font-extrabold text-3xl leading-tight">Conditions d’utilisation</h1>
      <p className="text-sm text-muted">Dernière mise à jour : {UPDATED_AT}</p>
    </div>

    <Section title="En bref">
      <List
        items={[
          'NerdsBattle est une app de révision par duels, gratuite, pour les élèves de la 6e à la Terminale.',
          'Elle affiche quelques publicités dans l’app Android. Le pass sans publicité est payant et n’est pas remboursable.',
          'On joue honnêtement et on respecte les autres élèves.',
          'En utilisant NerdsBattle, tu acceptes ces conditions et la politique de confidentialité.',
        ]}
      />
    </Section>

    <Section title="Qui propose NerdsBattle">
      <p>
        NerdsBattle est édité par un développeur indépendant basé à Abidjan, en Côte d’Ivoire. Pour toute question :{' '}
        <a className="text-brand font-semibold underline" href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a>.
      </p>
    </Section>

    <Section title="Ton compte">
      <List
        items={[
          'Tu peux utiliser l’app sans compte. Un compte est nécessaire pour le classement en ligne, les amis et le pass.',
          'Tu donnes des informations exactes et tu gardes ton mot de passe pour toi. Tu es responsable de ce qui se fait avec ton compte.',
          'Si tu as moins de 15 ans, demande l’accord d’un parent ou d’un responsable avant de créer un compte.',
          'Tu peux supprimer ton compte à tout moment depuis Profil, puis « Supprimer mon compte ».',
        ]}
      />
    </Section>

    <Section title="Bonne conduite">
      <p>Pour que les duels restent justes et agréables, il est interdit de :</p>
      <List
        items={[
          'tricher : utiliser un robot, un script, un autre appareil ou l’aide de quelqu’un pendant un duel classé ;',
          'choisir un pseudo ou une photo de profil insultants, choquants, sexuels, violents ou qui imitent une autre personne ;',
          'harceler, menacer ou se moquer d’un autre élève ;',
          'chercher à contourner la sécurité de l’app, à accéder aux données d’autres élèves ou à perturber le service.',
        ]}
      />
      <p>
        En cas d’abus, on peut retirer une photo ou un pseudo, annuler des résultats, retirer des points de classement,
        suspendre ou supprimer le compte, sans remboursement du pass. Tu peux bloquer un élève depuis l’onglet Amis.
      </p>
    </Section>

    <Section title="Le contenu pédagogique">
      <p>
        Les cours et les questions suivent les programmes ivoiriens. On fait de notre mieux pour qu’ils soient justes,
        mais une erreur peut se glisser : si tu en trouves une, écris-nous. NerdsBattle aide à
        réviser et ne remplace pas les cours de ton établissement. Aucun résultat à un examen n’est garanti.
      </p>
      <p>
        Les textes, questions, illustrations et la mascotte Delaty appartiennent à NerdsBattle. Tu peux les utiliser
        pour réviser, pas les copier pour les republier ou les vendre.
      </p>
    </Section>

    <Section title="Publicités">
      <p>
        L’app Android affiche au plus une publicité plein écran tous les 3 duels, entre deux duels et jamais pendant une
        question. Le site web n’en affiche pas. Les publicités financent les serveurs et permettent de garder
        NerdsBattle gratuit. Si un bloqueur empêche leur affichage, l’app peut te demander de le désactiver.
      </p>
    </Section>

    <Section id="pass" title="Le pass sans publicité">
      <List
        items={[
          'Prix : 2 500 FCFA, payés une seule fois via SasPay (Mobile Money ou carte). Ce n’est pas un abonnement : rien n’est prélevé ensuite.',
          'Ce qu’il donne : la suppression de toutes les publicités. Il ne débloque aucun contenu supplémentaire et ne donne aucun avantage dans les duels.',
          'Il est lié à ton compte, pas à ton téléphone. Il reste actif tant que ton compte existe et que NerdsBattle est en service.',
          'Il est personnel : il ne peut être ni transféré à un autre compte, ni revendu.',
        ]}
      />
      <p>
        <b>Aucun remboursement.</b> Le pass prend effet dès la confirmation du paiement, c’est pourquoi il n’est pas
        remboursable, y compris si tu supprimes ton compte ou si ton compte est suspendu pour non-respect de ces
        conditions. Cela ne s’applique pas aux cas où la loi impose un remboursement.
      </p>
      <p>
        Si tu as payé mais que le pass ne s’est pas activé, écris-nous avec la référence du paiement : on l’active ou on
        corrige le problème.
      </p>
    </Section>

    <Section title="Disponibilité du service">
      <p>
        On fait le maximum pour que NerdsBattle fonctionne en continu, sans pouvoir le garantir : maintenance, panne d’un
        prestataire ou de ta connexion. On peut faire évoluer l’app, ajouter ou retirer des fonctionnalités. Si
        NerdsBattle devait fermer, on préviendrait à l’avance.
      </p>
    </Section>

    <Section title="Responsabilité">
      <p>
        NerdsBattle est fourni tel quel. Dans les limites permises par la loi, on n’est pas responsable des pertes de
        données dues à un appareil, des interruptions de service ou de l’usage que tu fais de l’app.
      </p>
    </Section>

    <Section title="Changements et loi applicable">
      <p>
        Si ces conditions changent, la date en haut de la page est mise à jour. Ces conditions sont soumises au droit ivoirien. En cas de désaccord, écris-nous d’abord :
        on cherchera une solution à l’amiable.
      </p>
      <p>
        Voir aussi la{' '}
        <Link to="/confidentialite" className="text-brand font-semibold underline">politique de confidentialité</Link>.
      </p>
    </Section>
  </article>
);
