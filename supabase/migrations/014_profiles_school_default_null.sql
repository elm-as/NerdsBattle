-- Un nouveau compte n'est plus inscrit d'office au « Lycée Classique ».
alter table public.profiles alter column school_name drop default;
