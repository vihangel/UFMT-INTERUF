-- Chaveamento: mostra o apelido da atlética, como já faz get_game_detail.
-- O nome completo não cabia no cartão e aparecia cortado.
create or replace function public.get_bracket_games(p_modality_id uuid, p_series text)
returns table (
  game_id uuid, status text, series text, start_at timestamptz, modality text,
  phase text, venue_name text,
  team_a_id uuid, team_a_name text, team_a_logo text,
  team_b_id uuid, team_b_name text, team_b_logo text,
  score_a integer, score_b integer
)
language sql stable set search_path = ''
as $$
  select c.game_id, c.status, c.series, c.start_at, c.modality,
         public.bracket_phase(c.bracket_position), c.venue_name,
         c.team_a_id, coalesce(c.team_a_nickname, c.team_a_name), c.team_a_logo,
         c.team_b_id, coalesce(c.team_b_nickname, c.team_b_name), c.team_b_logo,
         c.score_a, c.score_b
  from public.game_cards c
  where c.modality_id = p_modality_id
    and c.series = p_series
    and c.bracket_position between 1 and 15
  order by c.start_at;
$$;
