-- Corrige les 5 formules de cours que KaTeX refusait (vérifié par scripts/scan-katex.mts).
-- \sideset n'existe pas dans KaTeX : on écrit les noyaux sous la forme {}^{A}_{Z}\mathrm{X}.
UPDATE public.courses
SET lesson = replace(lesson, 'mathbb{N}\\{1}$', 'mathbb{N}\\setminus\\{1\\}$')
WHERE id = 'maths-terminale-primitives-et-calcul-integral';

UPDATE public.courses
SET lesson = regexp_replace(lesson, '\\\\sideset\{\^\{([^}]*)\}\}\{_\{([^}]*)\}\}\{([^}]*)\}', '{}^{\1}_{\2}\\\\mathrm{\3}', 'g')
WHERE id = 'physique-terminale-reactions-nucleaires-spontanees';
