-- InterUFMT: atualiza o banco que já está no ar (criado em 2025), sem apagar dados.
--
-- Nenhuma tabela, coluna ou linha é removida. Tudo roda em uma única transação:
-- se algo falhar, nada muda.
--
-- O que muda:
--   * `execute_raw_sql` deixa de existir; o app chama funções com parâmetros;
--   * ninguém vê em quem outra pessoa votou, só o total por atlética;
--   * RGA e data de nascimento dos atletas só são visíveis para a organização;
--   * entram a tabela `profiles` e a exclusão de conta pelo app;
--   * o cálculo da classificação continua o mesmo.
--
-- Horários: o app grava e mostra o horário local sem converter fuso (14h em
-- Cuiabá fica gravado como 14:00+00). Por isso os filtros por dia usam UTC.

begin;

-- ---------------------------------------------------------------------------
-- 1. Tabelas
-- ---------------------------------------------------------------------------

create table public.profiles (
  id                   uuid primary key references auth.users (id) on delete cascade,
  selected_athletic_id uuid references public.athletics (id) on delete set null,
  accepted_terms_at    timestamptz,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);
create index profiles_selected_athletic_idx on public.profiles (selected_athletic_id);

-- O app novo identifica o voto só por user_id. As colunas votante_id e
-- user_email ficam para não quebrar a versão antiga.
alter table public.athletic_vote alter column votante_id drop not null;
alter table public.athletic_vote alter column user_id set not null;

create index if not exists games_venue_id_idx            on public.games (venue_id);
create index if not exists games_a_athletic_id_idx       on public.games (a_athletic_id);
create index if not exists games_b_athletic_id_idx       on public.games (b_athletic_id);
create index if not exists games_winner_athletic_id_idx  on public.games (winner_athletic_id);
create index if not exists athlete_game_athlete_id_idx   on public.athlete_game (athlete_id);
create index if not exists athlete_game_stats_code_idx   on public.athlete_game_stats (stat_code);
create index if not exists game_stats_code_idx           on public.game_stats (stat_code);
create index if not exists athletic_vote_athletic_id_idx on public.athletic_vote (athletic_id);
create index if not exists brackets_modality_id_idx      on public.brackets (modality_id);
create index if not exists points_athletic_id_idx        on public.points (athletic_id);

-- ---------------------------------------------------------------------------
-- 2. Funções internas (o schema private não é exposto pela API)
-- ---------------------------------------------------------------------------

create schema if not exists private;
revoke all on schema private from public;

create function private.is_admin() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.roles
    where user_id = (select auth.uid()) and role = 'admin'
  );
$$;

create function private.is_staff() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.roles
    where user_id = (select auth.uid()) and role in ('admin', 'moderator')
  );
$$;

revoke execute on all functions in schema private from public;
grant usage on schema private to authenticated;
grant execute on function private.is_admin(), private.is_staff() to authenticated;

create trigger set_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.brackets
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- 3. Permissões e RLS
-- ---------------------------------------------------------------------------

-- Parte do zero: remove as regras antigas e só vale o que for concedido abaixo.
do $$
declare
  p record;
begin
  for p in select tablename, policyname from pg_policies where schemaname = 'public' loop
    execute format('drop policy %I on public.%I', p.policyname, p.tablename);
  end loop;
end;
$$;
revoke all on all tables in schema public from anon, authenticated;

-- Conteúdo do campeonato: todos leem, a organização (admin/moderador) edita.
do $$
declare
  t text;
begin
  foreach t in array array[
    'athletics', 'modalities', 'venues', 'stat_definitions', 'games',
    'brackets', 'athlete_game', 'athlete_game_stats', 'game_stats',
    'league_socials', 'points'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('grant select on public.%I to anon, authenticated', t);
    execute format('grant insert, update, delete on public.%I to authenticated', t);
    execute format(
      'create policy "Leitura pública" on public.%I
         for select to anon, authenticated using (true)', t);
    execute format(
      'create policy "Organização insere" on public.%I
         for insert to authenticated with check ((select private.is_staff()))', t);
    execute format(
      'create policy "Organização altera" on public.%I
         for update to authenticated
         using ((select private.is_staff()))
         with check ((select private.is_staff()))', t);
    execute format(
      'create policy "Organização exclui" on public.%I
         for delete to authenticated using ((select private.is_staff()))', t);
  end loop;
end;
$$;

-- Atletas: contém RGA e nascimento, então a tabela é só da organização.
-- O público recebe nome, curso e idade pelas funções da seção 4.
alter table public.athletes enable row level security;
grant select, insert, update, delete on public.athletes to authenticated;
create policy "Só a organização" on public.athletes
  for all to authenticated
  using ((select private.is_staff()))
  with check ((select private.is_staff()));

-- Notícias: o público só lê as já publicadas (horário local de Cuiabá).
alter table public.news enable row level security;
grant select on public.news to anon, authenticated;
grant insert, update, delete on public.news to authenticated;
create policy "Leitura das publicadas" on public.news
  for select to anon, authenticated
  using (published_at <= (now() at time zone 'America/Cuiaba') at time zone 'UTC');
create policy "Só a organização" on public.news
  for all to authenticated
  using ((select private.is_staff()))
  with check ((select private.is_staff()));

-- Papéis: cada um lê o próprio; só admin lê todos e altera.
alter table public.roles enable row level security;
grant select, insert, update, delete on public.roles to authenticated;
create policy "Lê o próprio papel" on public.roles
  for select to authenticated using (user_id = (select auth.uid()));
create policy "Só admin gerencia" on public.roles
  for all to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

-- Perfil: cada um só acessa o próprio.
alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to authenticated;
create policy "Lê o próprio perfil" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "Cria o próprio perfil" on public.profiles
  for insert to authenticated with check (id = (select auth.uid()));
create policy "Altera o próprio perfil" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Votos: cada um só vê, cria e apaga o próprio, e só com e-mail da UFMT.
alter table public.athletic_vote enable row level security;
grant select, insert, delete on public.athletic_vote to authenticated;
create policy "Lê o próprio voto" on public.athletic_vote
  for select to authenticated using (user_id = (select auth.uid()));
create policy "Vota com e-mail da UFMT" on public.athletic_vote
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and lower((select auth.jwt()) ->> 'email') like '%@sou.ufmt.br'
  );
create policy "Apaga o próprio voto" on public.athletic_vote
  for delete to authenticated using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- 4. Consultas usadas pelo app
-- ---------------------------------------------------------------------------

-- Saem a função que aceitava qualquer SQL e a versão antiga desta consulta.
drop function public.execute_raw_sql(text);
drop function public.get_athletic_games(uuid, date);
drop function public.is_admin(uuid);

-- Jogo com nomes, logos e posição no chaveamento. Respeita o RLS das tabelas.
create view public.game_cards with (security_invoker = true) as
select
  g.id as game_id,
  g.start_at,
  g.status,
  g.series::text as series,
  g.modality_id,
  concat(m.name, ' ', m.gender::text) as modality,
  coalesce(g.athletics_standings ? 'id_atletics', false) as is_unique_game,
  g.athletics_standings -> 'id_atletics' as participant_ids,
  case when g.athletics_standings ? 'id_atletics' then
    jsonb_build_object('athletics_data', (
      select coalesce(jsonb_agg(jsonb_build_object('logo_url', a.logo_url) order by p.place), '[]'::jsonb)
      from jsonb_array_elements_text(g.athletics_standings -> 'id_atletics')
           with ordinality as p (athletic_id, place)
      join public.athletics a on a.id::text = p.athletic_id
    ))
  end as athletics_standings,
  (
    select min(array_position(b.heap_brackeat, g.id::text))
    from public.brackets b
    where b.modality_id = g.modality_id and b.series = g.series
  ) as bracket_position,
  v.name      as venue_name,
  ta.id       as team_a_id,
  ta.name     as team_a_name,
  ta.nickname as team_a_nickname,
  ta.logo_url as team_a_logo,
  tb.id       as team_b_id,
  tb.name     as team_b_name,
  tb.nickname as team_b_nickname,
  tb.logo_url as team_b_logo,
  g.score_a,
  g.score_b
from public.games g
join public.modalities m on m.id = g.modality_id
left join public.venues v on v.id = g.venue_id
left join public.athletics ta on ta.id = g.a_athletic_id
left join public.athletics tb on tb.id = g.b_athletic_id;

revoke all on public.game_cards from anon, authenticated;
grant select on public.game_cards to anon, authenticated;

create function public.bracket_phase(p_position integer) returns text
language sql immutable set search_path = ''
as $$
  select case
    when p_position = 1 then 'Final'
    when p_position between 2 and 3 then 'Semifinal'
    when p_position between 4 and 7 then 'Quartas'
    when p_position between 8 and 15 then 'Oitavas'
  end;
$$;

-- Calendário: jogos de uma série em um dia.
create function public.get_calendar_games(p_series text, p_date date)
returns table (
  game_id uuid, start_at timestamptz, status text, series text, modality_id uuid,
  athletics_standings jsonb, modality_phase text, venue_name text,
  team_a_id uuid, team_a_logo text, team_b_id uuid, team_b_logo text,
  score_a integer, score_b integer
)
language sql stable set search_path = ''
as $$
  select c.game_id, c.start_at, c.status, c.series, c.modality_id,
         c.athletics_standings,
         concat_ws(' - ', c.modality, public.bracket_phase(c.bracket_position)),
         c.venue_name, c.team_a_id, c.team_a_logo, c.team_b_id, c.team_b_logo,
         c.score_a, c.score_b
  from public.game_cards c
  where c.series = p_series
    and c.start_at >= p_date::timestamp at time zone 'UTC'
    and c.start_at < (p_date + 1)::timestamp at time zone 'UTC'
    and (c.is_unique_game or c.team_a_id is not null or c.team_b_id is not null)
  order by c.start_at;
$$;

-- Dias com jogos de uma série.
create function public.get_series_game_dates(p_series text)
returns date[]
language sql stable set search_path = ''
as $$
  select coalesce(array_agg(distinct (g.start_at at time zone 'UTC')::date), '{}')
  from public.games g
  where g.series::text = p_series;
$$;

-- Jogos de uma atlética em um dia.
create function public.get_athletic_games(p_athletic_id uuid, p_date date)
returns table (
  game_id uuid, start_at timestamptz, status text, series text, modality_id uuid,
  athletics_standings jsonb, modality_phase text, venue_name text,
  team_a_id uuid, team_a_logo text, team_b_id uuid, team_b_logo text,
  score_a integer, score_b integer
)
language sql stable set search_path = ''
as $$
  select c.game_id, c.start_at, c.status, c.series, c.modality_id,
         c.athletics_standings,
         concat_ws(' - ', c.modality, public.bracket_phase(c.bracket_position)),
         c.venue_name, c.team_a_id, c.team_a_logo, c.team_b_id, c.team_b_logo,
         c.score_a, c.score_b
  from public.game_cards c
  where (c.team_a_id = p_athletic_id
         or c.team_b_id = p_athletic_id
         or c.participant_ids ? p_athletic_id::text)
    and c.start_at >= p_date::timestamp at time zone 'UTC'
    and c.start_at < (p_date + 1)::timestamp at time zone 'UTC'
  order by c.start_at;
$$;

-- Dias com jogos de uma atlética.
create function public.get_athletic_game_dates(p_athletic_id uuid)
returns date[]
language sql stable set search_path = ''
as $$
  select coalesce(array_agg(distinct (g.start_at at time zone 'UTC')::date), '{}')
  from public.games g
  where g.a_athletic_id = p_athletic_id
     or g.b_athletic_id = p_athletic_id
     or g.athletics_standings -> 'id_atletics' ? p_athletic_id::text;
$$;

-- Modalidades que uma atlética disputa.
create function public.get_athletic_modalities(p_athletic_id uuid)
returns table (
  modality_id uuid, modality_name text, modality_gender text, modality_icon text,
  series text, statuses text[], is_unique_game boolean
)
language sql stable set search_path = ''
as $$
  select m.id, m.name, m.gender::text, m.icon, g.series::text,
         array_agg(distinct g.status),
         bool_or(g.a_athletic_id is null
                 and coalesce(g.athletics_standings ? 'id_atletics', false))
  from public.games g
  join public.modalities m on m.id = g.modality_id
  where g.a_athletic_id = p_athletic_id
     or g.b_athletic_id = p_athletic_id
     or g.athletics_standings -> 'id_atletics' ? p_athletic_id::text
  group by m.id, g.series
  order by m.name;
$$;

-- Chaveamento de uma modalidade em uma série.
create function public.get_bracket_games(p_modality_id uuid, p_series text)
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
         c.team_a_id, c.team_a_name, c.team_a_logo,
         c.team_b_id, c.team_b_name, c.team_b_logo,
         c.score_a, c.score_b
  from public.game_cards c
  where c.modality_id = p_modality_id
    and c.series = p_series
    and c.bracket_position between 1 and 15
  order by c.start_at;
$$;

-- Detalhe de um jogo entre duas equipes.
create function public.get_game_detail(p_game_id uuid)
returns table (
  game_id uuid, status text, start_at timestamptz, modality text, phase text,
  venue_name text,
  team_a_id uuid, team_a_name text, team_a_logo text,
  team_b_id uuid, team_b_name text, team_b_logo text,
  score_a integer, score_b integer
)
language sql stable set search_path = ''
as $$
  select c.game_id, c.status, c.start_at, c.modality,
         case
           when c.bracket_position between 4 and 15
             then public.bracket_phase(c.bracket_position) || ' de final'
           else coalesce(public.bracket_phase(c.bracket_position), '')
         end,
         c.venue_name,
         c.team_a_id, coalesce(c.team_a_nickname, c.team_a_name), c.team_a_logo,
         c.team_b_id, coalesce(c.team_b_nickname, c.team_b_name), c.team_b_logo,
         c.score_a, c.score_b
  from public.game_cards c
  where c.game_id = p_game_id;
$$;

-- As quatro funções abaixo são SECURITY DEFINER porque leem tabelas fechadas ao
-- público (athletes e athletic_vote). Elas devolvem só o que o app mostra.

-- Estatísticas de um jogo por equipe. A soma dos atletas tem prioridade sobre o
-- valor lançado direto para a equipe.
create function public.get_game_statistics(p_game_id uuid)
returns table (
  name text, code text, team_a_value integer, team_b_value integer, sort_order integer
)
language sql stable security definer set search_path = ''
as $$
  with from_athletes as (
    select s.stat_code,
           coalesce(sum(s.value) filter (where a.athletic_id = g.a_athletic_id), 0)::integer as value_a,
           coalesce(sum(s.value) filter (where a.athletic_id = g.b_athletic_id), 0)::integer as value_b
    from public.athlete_game_stats s
    join public.athletes a on a.id = s.athlete_id
    join public.games g on g.id = s.game_id
    where s.game_id = p_game_id
    group by s.stat_code
  ),
  merged as (
    select * from from_athletes
    union all
    select gs.stat_code, gs.valuea::integer, gs.valueb::integer
    from public.game_stats gs
    where gs.game_id = p_game_id
      and not exists (select 1 from from_athletes f where f.stat_code = gs.stat_code)
  )
  select d.name, d.code, x.value_a, x.value_b, d.sort_order
  from merged x
  join public.stat_definitions d on d.code = x.stat_code
  order by d.sort_order, d.name;
$$;

-- Atletas escalados em um jogo.
create function public.get_game_athletes(p_game_id uuid)
returns table (athlete_id uuid, full_name text, shirt_number integer, athletic_id uuid)
language sql stable security definer set search_path = ''
as $$
  select a.id, a.full_name, ag.shirt_number::integer, a.athletic_id
  from public.athlete_game ag
  join public.athletes a on a.id = ag.athlete_id
  where ag.game_id = p_game_id
  order by a.athletic_id, ag.shirt_number;
$$;

-- Ficha de um atleta em um jogo.
create function public.get_athlete_game_detail(p_athlete_id uuid, p_game_id uuid)
returns table (
  full_name text, course text, age integer, shirt_number integer, series text,
  name text, gender text, statistics jsonb
)
language sql stable security definer set search_path = ''
as $$
  select a.full_name, a.course,
         extract(year from age(a.birthdate))::integer,
         ag.shirt_number::integer, g.series::text, m.name, m.gender::text,
         (
           select jsonb_agg(jsonb_build_object(
                    'code', d.code, 'name', d.name,
                    'value', s.value, 'order', d.sort_order
                  ) order by d.sort_order)
           from public.athlete_game_stats s
           join public.stat_definitions d on d.code = s.stat_code
           where s.athlete_id = a.id and s.game_id = g.id
         )
  from public.athlete_game ag
  join public.athletes a on a.id = ag.athlete_id
  join public.games g on g.id = ag.game_id
  join public.modalities m on m.id = g.modality_id
  where ag.athlete_id = p_athlete_id and ag.game_id = p_game_id;
$$;

-- Torcidômetro: total de votos por atlética, sem revelar quem votou.
create function public.get_vote_ranking(p_series text)
returns table (nome text, logo text, pontos bigint)
language sql stable security definer set search_path = ''
as $$
  select coalesce(a.nickname, a.name), a.logo_url, count(*)
  from public.athletic_vote v
  join public.athletics a on a.id = v.athletic_id
  where a.series::text = p_series
  group by a.id
  order by count(*) desc, 1;
$$;

-- As visões antigas de votos passam a respeitar o RLS e saem da API pública.
alter view public.athletic_vote_counts set (security_invoker = true);
alter view public.athletic_vote_user_stats set (security_invoker = true);

-- Classificação: mantém as funções que já existiam, com search_path fixo.
alter function public.get_athletics_standings(public.series_type) stable set search_path = public;
alter function public.get_modality_standings(uuid, public.series_type) stable set search_path = public;
alter function public.set_updated_at() set search_path = '';
alter function public.update_athletic_vote_updated_at() set search_path = '';

-- Exclusão de conta pelo próprio usuário (exigência da Google Play). Não recebe
-- parâmetro: só apaga quem está logado. Perfil, papel e voto saem em cascata.
create function public.delete_my_account() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'É preciso estar logado para excluir a conta.'
      using errcode = '42501';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.delete_my_account() to authenticated;
grant execute on function
  public.bracket_phase(integer),
  public.get_calendar_games(text, date),
  public.get_series_game_dates(text),
  public.get_athletic_games(uuid, date),
  public.get_athletic_game_dates(uuid),
  public.get_athletic_modalities(uuid),
  public.get_bracket_games(uuid, text),
  public.get_game_detail(uuid),
  public.get_game_statistics(uuid),
  public.get_game_athletes(uuid),
  public.get_athlete_game_detail(uuid, uuid),
  public.get_vote_ranking(text),
  public.get_athletics_standings(public.series_type),
  public.get_modality_standings(uuid, public.series_type)
to anon, authenticated;

-- Acesso administrativo do servidor (chave secreta), nunca usada no app.
grant select, insert, update, delete on all tables in schema public to service_role;
grant execute on all functions in schema public to service_role;
revoke execute on function public.delete_my_account() from service_role;


commit;
