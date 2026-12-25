-- Tables de base du projet (créées avant les migrations de ce dépôt), pour les tests locaux.
-- Structure seulement, aucune donnée. Relevée le 25 décembre 2026.

create role anon; create role authenticated; create role service_role; create schema auth; create schema storage; create schema extensions;
grant usage on schema auth, public, storage to anon, authenticated;
create table auth.users(id uuid primary key, email text, raw_user_meta_data jsonb default '{}');
create table storage.buckets(id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects(id uuid default gen_random_uuid(), bucket_id text, name text, owner uuid);
create function storage.foldername(name text) returns text[] language sql as $$ select string_to_array(name,'/') $$;
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true),'')::uuid $$;
create function auth.role() returns text language sql stable as $$ select current_user::text $$;
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;create table public.profiles ("id" uuid not null,
  "name" text default 'Anonyme'::text not null check (char_length(name) <= 32),
  "player_tag" text unique,
  "avatar_url" text check (char_length(avatar_url) <= 512),
  "avatar_seed" text default 'default'::text not null check (char_length(avatar_seed) <= 512),
  "level_id" text default 'terminale-d'::text not null,
  "school_name" text,
  "city" text default 'Abidjan'::text,
  "country" text default 'CI'::text not null check (char_length(country) <= 8),
  "subjects" text[] default '{}'::text[] not null,
  "total_xp" integer default 0 not null check (total_xp >= 0 AND total_xp <= 9999999),
  "streak_count" integer default 0 not null check (streak_count >= 0),
  "streak_last" date,
  "elo" integer default 400 not null check (elo >= 200),
  "elo_rank" character varying default 'bronze'::character varying not null,
  "elo_division" character varying default 'III'::character varying not null,
  "wins" integer default 0 not null,
  "losses" integer default 0 not null,
  "win_streak" integer default 0 not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null,
  "is_banned" boolean default false,
  "ban_reason" text,
  "is_admin" boolean default false,
  "suspicious_flags_count" integer default 0,
  "username" text,
  "is_premium" boolean default false not null,
  "retention_data" jsonb default '{}'::jsonb not null,
  "last_seen_at" timestamp with time zone, primary key (id));
alter table public.profiles enable row level security;
create table public.friendships ("id" uuid default gen_random_uuid() not null,
  "user_id" uuid not null,
  "friend_id" uuid not null,
  "status" text default 'pending'::text not null check (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'declined'::text, 'blocked'::text])),
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null,
  "blocked_by" uuid, primary key (id));
alter table public.friendships enable row level security;
create table public.friend_challenges ("id" uuid default gen_random_uuid() not null,
  "challenger_id" uuid not null,
  "challenged_id" uuid not null,
  "room_id" uuid,
  "subject_id" text not null,
  "level_id" text not null,
  "status" text default 'pending'::text not null check (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'declined'::text, 'expired'::text])),
  "created_at" timestamp with time zone default now() not null,
  "expires_at" timestamp with time zone default (now() + '00:02:00'::interval) not null, primary key (id));
alter table public.friend_challenges enable row level security;
create table public.game_rooms ("id" uuid default gen_random_uuid() not null,
  "mode" text default '1v1'::text not null check (mode = ANY (ARRAY['1v1'::text, '2v2'::text, 'blitz'::text, 'friend'::text])),
  "subject_id" text,
  "level_id" text not null,
  "topic" text default ''::text not null,
  "room_code" text unique,
  "status" text default 'waiting'::text not null check (status = ANY (ARRAY['waiting'::text, 'ready'::text, 'playing'::text, 'done'::text, 'finished'::text, 'cancelled'::text])),
  "host_id" uuid not null,
  "guest_id" uuid,
  "host_name" text,
  "host_avatar" text,
  "host_avatar_seed" text,
  "host_elo" integer default 400,
  "host_xp" integer default 0,
  "guest_name" text,
  "guest_avatar" text,
  "guest_avatar_seed" text,
  "guest_elo" integer default 400,
  "guest_xp" integer default 0,
  "host_score" integer default 0 check (host_score >= 0),
  "guest_score" integer default 0 check (guest_score >= 0),
  "winner_id" uuid,
  "questions" jsonb default '[]'::jsonb,
  "created_at" timestamp with time zone default now() not null,
  "started_at" timestamp with time zone,
  "finished_at" timestamp with time zone,
  "updated_at" timestamp with time zone default now() not null,
  "host_answers" jsonb default '{}'::jsonb not null,
  "guest_answers" jsonb default '{}'::jsonb not null,
  "round_started_at" timestamp with time zone,
  "results_committed" boolean default false not null, primary key (id));
alter table public.game_rooms enable row level security;
create table public.game_room_secrets ("room_id" uuid not null,
  "answers" jsonb default '[]'::jsonb not null,
  "created_at" timestamp with time zone default now() not null, primary key (room_id));
alter table public.game_room_secrets enable row level security;
create table public.user_presence ("user_id" uuid not null,
  "status" text default 'online'::text not null check (status = ANY (ARRAY['online'::text, 'in_game'::text, 'away'::text, 'offline'::text])),
  "current_room_id" uuid,
  "last_seen" timestamp with time zone default now(),
  "updated_at" timestamp with time zone default now(), primary key (user_id));
alter table public.user_presence enable row level security;
create table public.quiz_history ("id" uuid default gen_random_uuid() not null,
  "user_id" uuid not null,
  "course_id" text not null check (char_length(course_id) <= 128),
  "subject_id" text not null check (char_length(subject_id) <= 32),
  "level_id" text not null check (char_length(level_id) <= 32),
  "mode" text default 'solo'::text not null check (mode = ANY (ARRAY['solo'::text, '1v1'::text, '2v2'::text, 'blitz'::text, 'friend'::text, 'challenge'::text])),
  "ranked" boolean default true not null,
  "score" smallint not null check (score >= 0),
  "accuracy" real not null check (accuracy >= 0::double precision AND accuracy <= 1::double precision),
  "correct" smallint default 0 not null,
  "total" smallint default 0 not null,
  "elo_change" integer default 0,
  "new_elo" integer,
  "played_at" timestamp with time zone default now() not null, primary key (id));
alter table public.quiz_history enable row level security;
create table public.subject_xp ("id" uuid default gen_random_uuid() not null,
  "user_id" uuid not null,
  "subject_id" text not null check (char_length(subject_id) <= 32),
  "xp" integer default 0 not null check (xp >= 0),
  "updated_at" timestamp with time zone default now() not null, primary key (id));
alter table public.subject_xp enable row level security;
create table public.courses ("id" text not null check (char_length(id) <= 128),
  "subject_id" text not null check (char_length(subject_id) <= 32),
  "level_id" text not null check (char_length(level_id) <= 32),
  "slug" text not null check (char_length(slug) <= 64),
  "title" text not null check (char_length(title) <= 128),
  "summary" text default ''::text not null check (char_length(summary) <= 512),
  "lesson" text default ''::text not null,
  "estimated_minutes" smallint default 8 not null check (estimated_minutes >= 1 AND estimated_minutes <= 60),
  "tags" text[] default '{}'::text[] not null,
  "questions" jsonb default '[]'::jsonb not null,
  "source" text default 'ai'::text not null check (source = ANY (ARRAY['ai'::text, 'manual'::text])),
  "created_by" uuid,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null, primary key (id));
alter table public.courses enable row level security;
create table public.generated_questions ("id" uuid default gen_random_uuid() not null,
  "course_id" text not null unique,
  "questions" jsonb default '[]'::jsonb not null,
  "generated_at" timestamp with time zone default now(),
  "created_at" timestamp with time zone default now(),
  "updated_at" timestamp with time zone default now(), primary key (id));
alter table public.generated_questions enable row level security;
create table public.question_reports ("id" uuid default gen_random_uuid() not null,
  "user_id" uuid,
  "question_id" text not null,
  "subject_id" text,
  "level_id" text,
  "question_json" jsonb,
  "created_at" timestamp with time zone default now() not null, primary key (id));
alter table public.question_reports enable row level security;
create table public.ai_rate_limits ("ip_hash" text not null,
  "request_count" integer default 1 not null,
  "window_start" timestamp with time zone default now() not null, primary key (ip_hash));
alter table public.ai_rate_limits enable row level security;
create table public.direct_challenges ("id" uuid default gen_random_uuid() not null,
  "sender_id" uuid not null,
  "receiver_id" uuid not null,
  "room_id" uuid,
  "subject_id" text not null,
  "level_id" text not null,
  "status" text default 'pending'::text not null check (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'declined'::text, 'expired'::text])),
  "created_at" timestamp with time zone default now() not null,
  "expires_at" timestamp with time zone default (now() + '00:00:45'::interval) not null, primary key (id));
alter table public.direct_challenges enable row level security;
create table public.friend_rivalries ("id" uuid default gen_random_uuid() not null,
  "user_a" uuid not null,
  "user_b" uuid not null,
  "a_wins" integer default 0 not null,
  "b_wins" integer default 0 not null,
  "ties" integer default 0 not null,
  "last_played_at" timestamp with time zone default now() not null, primary key (id));
alter table public.friend_rivalries enable row level security;
create table public.tournaments ("id" uuid default gen_random_uuid() not null,
  "title" text not null,
  "subject" text not null,
  "level_id" text not null,
  "entry_fee_fcfa" integer default 1000 not null,
  "entry_fee_eur" numeric default 1.50 not null,
  "cash_prize" text not null,
  "starts_at" timestamp with time zone not null,
  "max_slots" integer default 128 not null,
  "registered_count" integer default 0 not null,
  "status" text default 'open'::text not null check (status = ANY (ARRAY['draft'::text, 'open'::text, 'full'::text, 'in_progress'::text, 'ended'::text, 'closed'::text])),
  "google_play_sku" text not null unique,
  "created_by" uuid,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null,
  "combined_series" boolean default false not null,
  "combined_explanation" text,
  "domains_covered" text,
  "rules_summary" text,
  "prize_distribution" jsonb,
  "elimination_mode" text default 'best_of_3'::text not null,
  "wins_to_advance" integer default 2 not null,
  "points_threshold" integer default 30 not null,
  "questions_per_duel" integer default 5 not null,
  "time_per_question" integer default 30 not null,
  "tie_breaker" text default 'speed'::text not null,
  "total_rounds" integer default 3 not null, primary key (id));
alter table public.tournaments enable row level security;
create table public.tournament_registrations ("id" uuid default gen_random_uuid() not null,
  "tournament_id" uuid not null,
  "user_id" uuid not null,
  "amount" integer not null,
  "currency" text default 'XOF'::text not null,
  "payment_method" text default 'google_pay'::text not null,
  "payment_token" text,
  "status" text default 'success'::text not null check (status = ANY (ARRAY['pending'::text, 'success'::text, 'failed'::text, 'refunded'::text])),
  "created_at" timestamp with time zone default now() not null, primary key (id));
alter table public.tournament_registrations enable row level security;
create table public.anticheat_logs ("id" uuid default gen_random_uuid() not null,
  "user_id" uuid,
  "match_id" text,
  "infraction_type" text not null,
  "detail" text,
  "severity" text default 'medium'::text not null check (severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text])),
  "metadata" jsonb default '{}'::jsonb,
  "created_at" timestamp with time zone default now() not null, primary key (id));
alter table public.anticheat_logs enable row level security;
alter table public.friend_challenges add constraint friend_challenges_challenger_id_fkey foreign key (challenger_id) references public.profiles(id) on delete cascade;
alter table public.quiz_history add constraint quiz_history_user_id_fkey foreign key (user_id) references public.profiles(id) on delete cascade;
alter table public.friend_challenges add constraint friend_challenges_challenged_id_fkey foreign key (challenged_id) references public.profiles(id) on delete cascade;
alter table public.friendships add constraint friendships_friend_id_fkey foreign key (friend_id) references public.profiles(id) on delete cascade;
alter table public.profiles add constraint profiles_id_fkey foreign key (id) references auth.users(id) on delete cascade;
alter table public.anticheat_logs add constraint anticheat_logs_user_id_fkey foreign key (user_id) references public.profiles(id) on delete cascade;
alter table public.tournament_registrations add constraint tournament_registrations_user_id_fkey foreign key (user_id) references public.profiles(id) on delete cascade;
alter table public.tournaments add constraint tournaments_created_by_fkey foreign key (created_by) references public.profiles(id) on delete cascade;
alter table public.friendships add constraint friendships_user_id_fkey foreign key (user_id) references public.profiles(id) on delete cascade;
alter table public.friend_rivalries add constraint friend_rivalries_user_b_fkey foreign key (user_b) references public.profiles(id) on delete cascade;
alter table public.friend_rivalries add constraint friend_rivalries_user_a_fkey foreign key (user_a) references public.profiles(id) on delete cascade;
alter table public.direct_challenges add constraint direct_challenges_receiver_id_fkey foreign key (receiver_id) references public.profiles(id) on delete cascade;
alter table public.direct_challenges add constraint direct_challenges_sender_id_fkey foreign key (sender_id) references public.profiles(id) on delete cascade;
alter table public.subject_xp add constraint subject_xp_user_id_fkey foreign key (user_id) references public.profiles(id) on delete cascade;
alter table public.friendships add constraint friendships_blocked_by_fkey foreign key (blocked_by) references auth.users(id) on delete cascade;
alter table public.game_room_secrets add constraint game_room_secrets_room_id_fkey foreign key (room_id) references public.game_rooms(id) on delete cascade;
alter table public.game_rooms add constraint game_rooms_guest_id_fkey foreign key (guest_id) references auth.users(id) on delete cascade;
alter table public.game_rooms add constraint game_rooms_winner_id_fkey foreign key (winner_id) references auth.users(id) on delete cascade;
alter table public.game_rooms add constraint game_rooms_host_id_fkey foreign key (host_id) references auth.users(id) on delete cascade;
alter table public.direct_challenges add constraint direct_challenges_room_id_fkey foreign key (room_id) references public.game_rooms(id) on delete cascade;
alter table public.user_presence add constraint user_presence_current_room_id_fkey foreign key (current_room_id) references public.game_rooms(id) on delete cascade;
alter table public.user_presence add constraint user_presence_user_id_fkey foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.courses add constraint courses_created_by_fkey foreign key (created_by) references auth.users(id) on delete cascade;
alter table public.question_reports add constraint question_reports_user_id_fkey foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.tournament_registrations add constraint tournament_registrations_tournament_id_fkey foreign key (tournament_id) references public.tournaments(id) on delete cascade;


create policy "profiles: public read" on public.profiles for select using (true);
create policy "profiles: own update" on public.profiles for update using (auth.uid() = id);
create policy "profiles: own insert" on public.profiles for insert with check (auth.uid() = id);
create policy "courses: public read" on public.courses for select using (true);
create policy "rooms: select" on public.game_rooms for select using (status = 'waiting' or host_id = auth.uid() or guest_id = auth.uid());
create policy "rooms: update" on public.game_rooms for update using (host_id = auth.uid() or guest_id = auth.uid());
create policy "history: own read" on public.quiz_history for select using (auth.uid() = user_id);
create policy "history: own insert" on public.quiz_history for insert with check (auth.uid() = user_id);
create policy "subject_xp: public read" on public.subject_xp for select using (true);
  
create view public.leaderboard_by_subject as select user_id, subject_id, xp from public.subject_xp;
create view public.leaderboard_schools as select school_name, count(*) n from public.profiles group by 1;
create function public.handle_new_user() returns trigger language plpgsql security definer as $$ begin insert into public.profiles(id,name,avatar_seed) values(new.id, coalesce(new.raw_user_meta_data->>'name','Élève'),'x') on conflict do nothing; return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();
create function public.validate_battle_answer(uuid,text,integer,text,integer) returns int language sql as 'select 1';
create function public.get_quiz_questions(text) returns int language sql as 'select 1';
create function public.validate_answer(text,text,text) returns int language sql as 'select 1';
create function public.create_friend_battle_room(text,text,text) returns int language sql as 'select 1';
create function public.join_friend_battle_room(text) returns int language sql as 'select 1';
create function public.get_user_stats(uuid) returns int language sql as 'select 1';
