import 'quiz_question.dart';

/// Banque initiale de questions de terminale (Maths, PC, SVT, Philo, Histoire).
/// Permet de jouer immédiatement sans latence réseau.
const sampleQuizQuestions = <QuizQuestion>[
  QuizQuestion(
    id: 'math_01',
    subject: 'maths',
    prompt: 'Quelle est la solution générale de l\'équation différentielle y\' = 3y ?',
    options: ['y = K e^(3x)', 'y = K e^(-3x)', 'y = 3x + K', 'y = ln(3x) + K'],
    correctIndex: 0,
    explanation: 'Les solutions de y\' = ay sont de la forme y(x) = K e^(ax).',
  ),
  QuizQuestion(
    id: 'pc_01',
    subject: 'physique',
    prompt: 'Dans un mouvement rectiligne uniforme, l\'accélération du centre d\'inertie est :',
    options: ['Constante et non nulle', 'Nulle', 'Proportionnelle au temps', 'Égale à la vitesse'],
    correctIndex: 1,
    explanation: 'La vitesse étant constante, sa dérivée (l\'accélération) est rigoureusement nulle.',
  ),
  QuizQuestion(
    id: 'svt_01',
    subject: 'svt',
    prompt: 'Quelle molécule transporte l\'information génétique du noyau vers le cytoplasme ?',
    options: ['L\'ADN polymérase', 'L\'ARN messager', 'Le ribosome', 'L\'ATP synthétase'],
    correctIndex: 1,
    explanation: 'L\'ARNm est transcrit dans le noyau puis migre vers le cytoplasme pour la traduction.',
  ),
  QuizQuestion(
    id: 'philo_01',
    subject: 'philosophie',
    prompt: 'Pour René Descartes, quelle est la première vérité indubitable ?',
    options: ['L\'existence de Dieu', 'L\'existence du monde sensible', 'Le Cogito (« Je pense, donc je suis »)', 'La morale par provision'],
    correctIndex: 2,
    explanation: 'Le doute méthodique aboutit au Cogito comme fondement inébranlable.',
  ),
  QuizQuestion(
    id: 'math_02',
    subject: 'maths',
    prompt: 'Quelle est la dérivée de la fonction f(x) = ln(x) sur ]0, +∞[ ?',
    options: ['f\'(x) = e^x', 'f\'(x) = 1/x', 'f\'(x) = 1/(2x)', 'f\'(x) = x'],
    correctIndex: 1,
    explanation: 'La dérivée usuelle du logarithme népérien est 1/x.',
  ),
];
