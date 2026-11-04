import 'quiz_question.dart';

/// Banque officielle de questions conformes aux programmes scolaires ivoiriens
/// (Collège & Lycée / Baccalauréat) avec formules scientifiques KaTeX.
const officialCurriculumQuestions = <QuizQuestion>[
  // ─── MATHÉMATIQUES ────────────────────────────────────────────────────
  QuizQuestion(
    id: 'math_integ_01',
    subject: 'maths',
    prompt: r'Quelle est la valeur de l’intégrale $\int_1^2 3 \, dx$ ?',
    options: ['0', '3', '6', '9'],
    correctIndex: 1,
    explanation:
        r'Une primitive de la constante $3$ est $F(x) = 3x$. Donc $[3x]_1^2 = 6 - 3 = 3$.',
  ),
  QuizQuestion(
    id: 'math_integ_02',
    subject: 'maths',
    prompt:
        r'Si $F$ est une primitive de $f$ sur $[a, b]$, alors $\int_a^b f(x) \, dx =$ ?',
    options: [
      r'$F(b) - F(a)$',
      r'$F(a) - F(b)$',
      r'$F(b) + F(a)$',
      r'$F(x)$',
    ],
    correctIndex: 0,
    explanation:
        r'D’après le théorème fondamental de l’analyse, $\int_a^b f(x)dx = F(b) - F(a)$.',
  ),
  QuizQuestion(
    id: 'math_complex_01',
    subject: 'maths',
    prompt: r'Quel est le module du nombre complexe $z = 3 + 4i$ ?',
    options: ['5', '7', '25', r'$\sqrt{7}$'],
    correctIndex: 0,
    explanation: r'$|z| = \sqrt{3^2 + 4^2} = \sqrt{9 + 16} = \sqrt{25} = 5$.',
  ),
  QuizQuestion(
    id: 'math_complex_02',
    subject: 'maths',
    prompt:
        r'Dans le plan complexe, quel est l’argument du nombre imaginaire pur $z = 2i$ ?',
    options: [r'$\frac{\pi}{2}$', r'$\pi$', r'$0$', r'$-\frac{\pi}{2}$'],
    correctIndex: 0,
    explanation:
        r'Tout nombre imaginaire pur à partie imaginaire positive a pour argument principal $\frac{\pi}{2} [2\pi]$.',
  ),
  QuizQuestion(
    id: 'math_eqdiff_01',
    subject: 'maths',
    prompt:
        r'Quelle est la forme générale des solutions de l’équation différentielle $y’ = 3y$ ?',
    options: [
      r'$y(x) = K e^{3x}$',
      r'$y(x) = K e^{-3x}$',
      r'$y(x) = 3x + K$',
      r'$y(x) = \ln(3x) + K$',
    ],
    correctIndex: 0,
    explanation:
        r'Les solutions de l’équation différentielle linéaire $y’ = ay$ sont $y(x) = K e^{ax}$ où $K \in \mathbb{R}$.',
  ),

  // ─── PHYSIQUE-CHIMIE ──────────────────────────────────────────────────
  QuizQuestion(
    id: 'pc_mvt_01',
    subject: 'physique',
    prompt:
        r'Dans un mouvement rectiligne uniforme, le vecteur accélération $\vec{a}$ est :',
    options: [
      r'Nul ($\vec{a} = \vec{0}$)',
      'Constant et non nul',
      'Proportionnel au temps',
      'Égal à la vitesse',
    ],
    correctIndex: 0,
    explanation:
        r'Le vecteur vitesse étant constant, sa dérivée temporelle $\vec{a} = \frac{d\vec{v}}{dt}$ est nulle.',
  ),
  QuizQuestion(
    id: 'pc_newton_01',
    subject: 'physique',
    prompt: r'Selon la deuxième loi de Newton dans un référentiel galiléen :',
    options: [
      r'$\sum \vec{F}_{ext} = m \vec{a}_G$',
      r'$\sum \vec{F}_{ext} = \frac{1}{2} m \vec{v}^2$',
      r'$\sum \vec{F}_{ext} = \vec{0}$',
      r'$\sum \vec{F}_{ext} = m \vec{v}$',
    ],
    correctIndex: 0,
    explanation:
        r'La somme vectorielle des forces extérieures appliquées à un solide est égale au produit de sa masse par l’accélération de son centre d’inertie.',
  ),
  QuizQuestion(
    id: 'pc_energie_01',
    subject: 'physique',
    prompt:
        r'Quelle est l’expression de l’énergie cinétique $E_c$ d’un solide de masse $m$ en translation à la vitesse $v$ ?',
    options: [
      r'$E_c = \frac{1}{2} m v^2$',
      r'$E_c = m g h$',
      r'$E_c = m v$',
      r'$E_c = \frac{1}{2} m^2 v$',
    ],
    correctIndex: 0,
    explanation:
        r'L’énergie cinétique de translation d’un solide de masse $m$ est $E_c = \frac{1}{2} m v^2$.',
  ),

  // ─── SVT ──────────────────────────────────────────────────────────────
  QuizQuestion(
    id: 'svt_adn_01',
    subject: 'svt',
    prompt:
        'Quelle molécule intermédiaire transporte l’information génétique du noyau vers les ribosomes du cytoplasme ?',
    options: [
      'L’ARN messager (ARNm)',
      'L’ADN polymérase',
      'Le réticulum endoplasmique',
      'L’ATP synthétase',
    ],
    correctIndex: 0,
    explanation:
        'L’ARNm est transcrit dans le noyau à partir du brin matrice de l’ADN, puis exporté dans le cytoplasme.',
  ),
  QuizQuestion(
    id: 'svt_meiose_01',
    subject: 'svt',
    prompt:
        'Lors de quelle phase de la méiose se déroule le brassage intra-chromosomique (crossing-over) ?',
    options: ['Prophase I', 'Anaphase I', 'Métaphase II', 'Télophase II'],
    correctIndex: 0,
    explanation:
        'Le crossing-over se produit pendant l’appariement des chromosomes homologues en prophase I.',
  ),
  QuizQuestion(
    id: 'svt_neuro_01',
    subject: 'svt',
    prompt:
        'Quel est le neurotransmetteur libéré au niveau de la plaque motrice neuromusculaire ?',
    options: ['L’acétylcholine', 'La dopamine', 'L’adrénaline', 'Le GABA'],
    correctIndex: 0,
    explanation:
        'Dans la synapse neuromusculaire excitatrice, l’arrivée du potentiel d’action déclenche l’exocytose d’acétylcholine.',
  ),

  // ─── HISTOIRE-GÉOGRAPHIE ──────────────────────────────────────────────
  QuizQuestion(
    id: 'hg_ci_01',
    subject: 'histoire',
    prompt:
        'À quelle date la République de Côte d’Ivoire a-t-elle proclamé son indépendance ?',
    options: ['7 août 1960', '7 août 1958', '1er janvier 1960', '3 août 1960'],
    correctIndex: 0,
    explanation:
        'La Côte d’Ivoire accède à la souveraineté internationale le 7 août 1960 sous la présidence de Félix Houphouët-Boigny.',
  ),
  QuizQuestion(
    id: 'hg_onu_01',
    subject: 'histoire',
    prompt:
        'Lors de quelle conférence fut signée la Charte fondatrice de l’Organisation des Nations Unies (ONU) en juin 1945 ?',
    options: [
      'Conférence de San Francisco',
      'Conférence de Yalta',
      'Conférence de Bretton Woods',
      'Conférence de Bandung',
    ],
    correctIndex: 0,
    explanation:
        'La Charte des Nations Unies a été signée le 26 juin 1945 par 50 États lors de la Conférence de San Francisco.',
  ),
  QuizQuestion(
    id: 'hg_eco_01',
    subject: 'histoire',
    prompt:
        'Quelle culture de rente place la Côte d’Ivoire au premier rang mondial de la production ?',
    options: ['Le cacao', 'Le café arabica', 'Le coton', 'La canne à sucre'],
    correctIndex: 0,
    explanation:
        'La Côte d’Ivoire assure plus de 40 % de l’offre mondiale de fèves de cacao.',
  ),

  // ─── PHILOSOPHIE ──────────────────────────────────────────────────────
  QuizQuestion(
    id: 'philo_descartes_01',
    subject: 'philosophie',
    prompt:
        'Pour René Descartes dans les « Méditations métaphysiques », quelle est la première certitude qui résiste au doute hyperbolique ?',
    options: [
      'Le Cogito (« Je pense, donc je suis »)',
      'L’existence du monde sensible',
      'La véracité des sens',
      'Les théorèmes de géométrie',
    ],
    correctIndex: 0,
    explanation:
        'Même si un malin génie me trompe, pour être trompé, il faut nécessairement que je sois : « Cogito, ergo sum ».',
  ),
  QuizQuestion(
    id: 'philo_kant_01',
    subject: 'philosophie',
    prompt:
        'Chez Emmanuel Kant, comment qualifie-t-on la loi morale universelle inconditionnelle ?',
    options: [
      'L’impératif catégorique',
      'L’impératif hypothétique',
      'Le relativisme moral',
      'Le principe d’utilité',
    ],
    correctIndex: 0,
    explanation:
        'L’impératif catégorique commande sans condition morale particulière.',
  ),

  // ─── FRANÇAIS & LITTÉRATURE ───────────────────────────────────────────
  QuizQuestion(
    id: 'fra_lumieres_01',
    subject: 'francais',
    prompt:
        'Au XVIIIe siècle, quel mouvement intellectuel réunit Voltaire, Diderot, Rousseau et Montesquieu ?',
    options: [
      'Le mouvement des Lumières',
      'Le Romantisme',
      'Le Classicisme',
      'Le Symbolisme',
    ],
    correctIndex: 0,
    explanation:
        'Les Lumières prônent l’exercice de la raison critique contre les préjugés et le fanatisme.',
  ),
  QuizQuestion(
    id: 'fra_kourouma_01',
    subject: 'francais',
    prompt:
        'Quel écrivain ivoirien est l’auteur du célèbre roman « Les Soleils des indépendances » ?',
    options: [
      'Ahmadou Kourouma',
      'Bernard Binlin Dadié',
      'Amadou Koné',
      'Véronique Tadjo',
    ],
    correctIndex: 0,
    explanation:
        'Publié en 1968, « Les Soleils des indépendances » est le chef-d’œuvre d’Ahmadou Kourouma.',
  ),

  // ─── ANGLAIS ──────────────────────────────────────────────────────────
  QuizQuestion(
    id: 'ang_cond_01',
    subject: 'anglais',
    prompt:
        'Complétez : « If she had studied harder for the exam, she ___ passed. »',
    options: ['would have', 'will have', 'had', 'would'],
    correctIndex: 0,
    explanation:
        'Third conditional (regret dans le passé) : If + Past Perfect, would have + past participle.',
  ),
  QuizQuestion(
    id: 'ang_passive_01',
    subject: 'anglais',
    prompt:
        'Quelle est la forme passive correcte de : « The students solved the equation » ?',
    options: [
      'The equation was solved by the students.',
      'The equation is solved by the students.',
      'The equation has solved by the students.',
      'The equation were solved by the students.',
    ],
    correctIndex: 0,
    explanation:
        'Au prétérit passif : was/were + participe passé du verbe.',
  ),

  // ─── EDHC ─────────────────────────────────────────────────────────────
  QuizQuestion(
    id: 'edhc_inst_01',
    subject: 'edhc',
    prompt:
        'En République de Côte d’Ivoire, quelle institution détient le pouvoir législatif (vote des lois) ?',
    options: [
      'Le Parlement (Assemblée nationale et Sénat)',
      'Le Conseil constitutionnel',
      'La Cour de cassation',
      'Le Gouvernement',
    ],
    correctIndex: 0,
    explanation:
        'Selon la Constitution ivoirienne, le pouvoir législatif est exercé par le Parlement bicaméral.',
  ),

  // ─── ESPAGNOL ─────────────────────────────────────────────────────────
  QuizQuestion(
    id: 'esp_gram_01',
    subject: 'espagnol',
    prompt:
        'Complétez avec la forme correcte du subjonctif : « Es necesario que tú ___ la verdad. »',
    options: ['digas', 'dices', 'decir', 'dirás'],
    correctIndex: 0,
    explanation:
        'L’expression d’obligation impersonnelle « Es necesario que » est toujours suivie du subjonctif présent (« digas »).',
  ),

  // ─── ALLEMAND ─────────────────────────────────────────────────────────
  QuizQuestion(
    id: 'all_gram_01',
    subject: 'allemand',
    prompt:
        'Quelle est la place du verbe conjugué dans une proposition subordonnée introduite par « weil » en allemand ?',
    options: [
      'En toute fin de proposition',
      'En deuxième position',
      'En première position',
      'Juste après le sujet',
    ],
    correctIndex: 0,
    explanation:
        'La conjonction de subordination « weil » rejette obligatoirement le verbe conjugué à la fin de la proposition subordonnée.',
  ),

  // ─── ÉDUCATION MUSICALE & EPS ─────────────────────────────────────────
  QuizQuestion(
    id: 'mus_solf_01',
    subject: 'education-musicale',
    prompt:
        'En solfège, combien de temps vaut une blanche dans une mesure à 4/4 ?',
    options: ['2 temps', '1 temps', '4 temps', '1/2 temps'],
    correctIndex: 0,
    explanation:
        'Dans une mesure en 4/4, la ronde vaut 4 temps, la blanche vaut 2 temps et la noire vaut 1 temps.',
  ),
  QuizQuestion(
    id: 'eps_physio_01',
    subject: 'eps',
    prompt:
        'Quel est l’objectif principal de l’échauffement cardiovasculaire et articulaire avant une épreuve sportive ?',
    options: [
      'Élever la température corporelle et prévenir les blessures',
      'Épuiser les réserves de glycogène',
      'Diminuer la fréquence cardiaque au repos',
      'Bloquer la sudation',
    ],
    correctIndex: 0,
    explanation:
        'L’échauffement prépare le système cardiorespiratoire et augmente l’élasticité musculaire et tendineuse.',
  ),
];
