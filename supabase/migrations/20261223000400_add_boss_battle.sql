-- 마왕전 ----------------------------------------------------------------

-- 초. 파밍 시간이 다 되면 마왕전이 시작되고, 마왕전 시간은 따로 센다
alter table public.game_settings
    add column farming_time_limit double precision not null default 600 check (farming_time_limit > 0),
    add column boss_time_limit double precision not null default 180 check (boss_time_limit > 0);

-- 이름과 순서는 Unity의 BossPatternType과 맞춘다
create type public.boss_pattern_type as enum ('Attack', 'Stomp', 'MeteorFall', 'Breaker');

-- 마왕의 능력치. 행은 하나만 둔다
create table public.boss_status (
    id boolean primary key default true check (id),
    max_health double precision not null check (max_health > 0),
    attack_power double precision not null check (attack_power >= 0),
    move_speed double precision not null check (move_speed >= 0),
    -- 패턴 하나를 끝내고 다음 패턴을 고를 때까지 쫓아가기만 하는 시간(초)
    action_interval double precision not null check (action_interval >= 0)
);

-- 거리의 단위는 월드 좌표다. 바닥을 비스듬히 보는 화면이라 세로 거리는 Unity에서 더 멀게 친다
create table public.boss_patterns (
    pattern public.boss_pattern_type primary key,
    -- 마왕의 공격력에 곱하는 피해 배수
    damage_multiplier double precision not null check (damage_multiplier >= 0),
    -- Looty와의 거리가 이 사이일 때만 고른다
    min_range double precision not null check (min_range >= 0),
    max_range double precision not null,
    -- 피해를 주는 반경
    hit_range double precision not null check (hit_range > 0),
    -- 멈춰 서서 전조를 보이는 시간(초). 0이면 바로 공격한다
    windup double precision not null check (windup >= 0),
    -- 다시 쓸 수 있을 때까지의 시간(초)
    cooldown double precision not null check (cooldown >= 0),
    -- 쓸 수 있는 패턴이 여럿이면 이 값에 비례해 고른다
    weight integer not null check (weight >= 0),
    check (max_range >= min_range)
);

insert into public.boss_status (max_health, attack_power, move_speed, action_interval)
values (1500, 10, 2.2, 1.2);

insert into public.boss_patterns
    (pattern, damage_multiplier, min_range, max_range, hit_range, windup, cooldown, weight)
values
    ('Attack', 1, 0, 2.4, 2.8, 0, 0, 50),
    ('Stomp', 1.5, 0, 2.6, 2.6, 0.5, 6, 30),
    ('MeteorFall', 2, 2, 100, 1.5, 0.4, 9, 30),
    ('Breaker', 3, 2, 100, 1.5, 0.4, 14, 20);

alter table public.boss_status enable row level security;
alter table public.boss_patterns enable row level security;
revoke all on public.boss_status, public.boss_patterns from anon, authenticated;
grant select on public.boss_status, public.boss_patterns to anon, authenticated;
create policy "read boss_status" on public.boss_status for select to anon, authenticated using (true);
create policy "read boss_patterns" on public.boss_patterns for select to anon, authenticated using (true);

-- 회차와 결과 화면의 기록. 회차는 환생할 때마다 1씩 늘고, total_로 시작하는 값은 모든 회차를 더한다
alter table public.players
    add column run_count integer not null default 1 check (run_count > 0),
    -- 이번 회차에 파밍한 시간(초)
    add column run_time double precision not null default 0 check (run_time >= 0),
    add column total_upgrades integer not null default 0 check (total_upgrades >= 0),
    add column total_clicks bigint not null default 0 check (total_clicks >= 0);

-- 아직 환생이 없어 모두 첫 회차이므로, 지금까지의 기록이 곧 이번 회차의 기록이다
update public.players
set run_time = play_time,
    total_upgrades = weapon_upgrades + helmet_upgrades + ring_upgrades + amulet_upgrades;

grant update (run_count, run_time, total_upgrades, total_clicks) on public.players to authenticated;
