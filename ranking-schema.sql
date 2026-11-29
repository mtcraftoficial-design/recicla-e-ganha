-- Executar no SQL Editor do projeto Supabase que vai alojar o ranking.
-- Guarda apenas alcunhas e pontuações. Não guardar dados pessoais.
create table if not exists public.game_scores (
  player_id uuid primary key default gen_random_uuid(),
  nickname text not null check (char_length(nickname) between 2 and 18),
  score integer not null check (score between 0 and 170),
  updated_at timestamptz not null default now()
);

alter table public.game_scores enable row level security;
grant select, insert on public.game_scores to anon, authenticated;
revoke update, delete on public.game_scores from anon, authenticated;

drop policy if exists "public can read game ranking" on public.game_scores;
create policy "public can read game ranking"
  on public.game_scores for select to anon, authenticated using (true);

drop policy if exists "public can submit game score" on public.game_scores;
create policy "public can submit game score"
  on public.game_scores for insert to anon, authenticated with check (true);

drop policy if exists "public can update game score" on public.game_scores;
drop trigger if exists game_scores_keep_highest on public.game_scores;
drop function if exists public.keep_highest_game_score();
