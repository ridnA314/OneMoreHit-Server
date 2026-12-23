-- 플레이 기록 --------------------------------------------------------------

-- 밸런스 조정에 쓸 플레이 기록을 제공할지에 대한 답. 진행도 저장과는 관계없다
alter table public.players
    add column is_play_log_agreed boolean not null default false,
    -- 답한 동의서의 버전. 0이면 아직 답하지 않았다
    add column play_log_consent_version integer not null default 0 check (play_log_consent_version >= 0),
    add column play_log_answered_at timestamptz;

-- 답한 시각은 트리거가 적으므로 클라이언트가 고치지 못한다
grant update (is_play_log_agreed, play_log_consent_version) on public.players to authenticated;

-- 이름과 순서는 Unity의 PlayRunResult와 맞춘다
create type public.play_run_result as enum ('Playing', 'GameOver', 'GameClear');

-- 동의한 플레이어의 회차별 기록. 회차마다 한 행이고, 플레이하는 동안 같은 행을 덮어쓴다
create table public.play_runs (
    player_id uuid not null references public.players (id) on delete cascade,
    run_count integer not null check (run_count > 0),
    app_version text not null,
    result public.play_run_result not null default 'Playing',
    -- 기록을 시작한 때의 파밍 시간(초). 0보다 크면 회차 중간에 동의한 것이라 앞부분이 없다
    recorded_from double precision not null default 0 check (recorded_from >= 0),
    farming_time double precision not null default 0 check (farming_time >= 0),
    earned_gold bigint not null default 0 check (earned_gold >= 0),
    clicks bigint not null default 0 check (clicks >= 0),
    spawned_bundles integer not null default 0 check (spawned_bundles >= 0),
    opened_bundles integer not null default 0 check (opened_bundles >= 0),
    sold_items integer not null default 0 check (sold_items >= 0),
    -- 이번 회차에 갖고 있던 스킬. [{"type": 0, "level": 1}]
    skills jsonb not null default '[]' check (jsonb_typeof(skills) = 'array'),
    -- 강화를 산 순서. time은 파밍 시간(초). [{"type": 0, "stage": 1, "level": 1, "cost": 40, "time": 29.4}]
    purchases jsonb not null default '[]' check (jsonb_typeof(purchases) = 'array'),
    -- 일정한 간격으로 적은 누적값. [{"time": 10, "earned_gold": 6, "clicks": 30, "opened_bundles": 1, "sold_items": 1}]
    timeline jsonb not null default '[]' check (jsonb_typeof(timeline) = 'array'),
    -- 마왕전에 들어간 횟수. 도중에 끄고 다시 들어가면 는다. 아래 값은 마지막 마왕전의 것이다
    boss_tries integer not null default 0 check (boss_tries >= 0),
    boss_time double precision not null default 0 check (boss_time >= 0),
    boss_health double precision not null default 0 check (boss_health >= 0),
    boss_max_health double precision not null default 0 check (boss_max_health >= 0),
    looty_health double precision not null default 0 check (looty_health >= 0),
    looty_max_health double precision not null default 0 check (looty_max_health >= 0),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    primary key (player_id, run_count)
);

create trigger play_runs_set_updated_at before update on public.play_runs
for each row execute function public.set_updated_at();

-- 동의하지 않는다고 답하면 그동안 모은 기록도 지운다
create function public.apply_play_log_consent() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
    new.play_log_answered_at = now();
    if not new.is_play_log_agreed then
        delete from public.play_runs where player_id = new.id;
    end if;
    return new;
end;
$$;

create trigger players_apply_play_log_consent
before update of is_play_log_agreed, play_log_consent_version on public.players
for each row execute function public.apply_play_log_consent();

revoke execute on function public.apply_play_log_consent() from public, anon, authenticated;

alter table public.play_runs enable row level security;
revoke all on public.play_runs from anon, authenticated;
grant select on public.play_runs to authenticated;
grant insert (
    player_id, run_count, app_version, result, recorded_from, farming_time, earned_gold, clicks,
    spawned_bundles, opened_bundles, sold_items, skills, purchases, timeline,
    boss_tries, boss_time, boss_health, boss_max_health, looty_health, looty_max_health
), update (
    player_id, run_count, app_version, result, recorded_from, farming_time, earned_gold, clicks,
    spawned_bundles, opened_bundles, sold_items, skills, purchases, timeline,
    boss_tries, boss_time, boss_health, boss_max_health, looty_health, looty_max_health
) on public.play_runs to authenticated;

-- 자기 기록만 다루고, 동의한 동안에만 쓸 수 있다
create policy "read own play_runs" on public.play_runs for select to authenticated
using ((select auth.uid()) = player_id);
create policy "insert own play_runs" on public.play_runs for insert to authenticated
with check (
    (select auth.uid()) = player_id
    and exists (select 1 from public.players where players.id = play_runs.player_id and players.is_play_log_agreed)
);
create policy "update own play_runs" on public.play_runs for update to authenticated
using ((select auth.uid()) = player_id)
with check (
    (select auth.uid()) = player_id
    and exists (select 1 from public.players where players.id = play_runs.player_id and players.is_play_log_agreed)
);
