-- Executar no SQL Editor do projeto Supabase que vai alojar o ranking.
-- Tabela pública isolada do site. Não guardar nomes completos, emails ou outros dados pessoais.
create table if not exists public.game_scores (
  player_id uuid primary key,
  nickname text not null check (char_length(nickname) between 2 and 18),
  score integer not null check (score between 0 and 170),
  updated_at timestamptz not null default now()
);

alter table public.game_scores enable row level security;

grant select on public.game_scores to anon, authenticated;
grant insert, update on public.game_scores to anon, authenticated;

drop policy if exists "public can read game ranking" on public.game_scores;
create policy "public can read game ranking"
  on public.game_scores for select to anon, authenticated using (true);

drop policy if exists "public can submit game score" on public.game_scores;
create policy "public can submit game score"
  on public.game_scores for insert to anon, authenticated with check (true);

drop policy if exists "public can update game score" on public.game_scores;
create policy "public can update game score"
  on public.game_scores for update to anon, authenticated using (true) with check (true);

-- Só permite guardar uma pontuação se for superior ao recorde atual.
create or replace function public.keep_highest_game_score()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and new.score <= old.score then
    new.score := old.score;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists game_scores_keep_highest on public.game_scores;
create trigger game_scores_keep_highest before update on public.game_scores
for each row execute function public.keep_highest_game_score();
