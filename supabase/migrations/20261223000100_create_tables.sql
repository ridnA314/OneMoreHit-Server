-- 이름과 순서는 Unity의 같은 이름 enum과 맞춘다
create type public.bundle_grade as enum ('Common', 'Rare', 'Epic', 'Legendary', 'Mythic');
create type public.upgrade_type as enum ('Weapon', 'Helmet', 'Ring', 'Amulet');
create type public.upgrade_effect as enum ('TearGaugeReduction', 'ItemValue', 'BundleWeight', 'BundleCount');
create type public.upgrade_combat_effect as enum (
    'None', 'Damage', 'MaxHealth', 'DamageReduction', 'HeadbuttDamage', 'HeadbuttKnockback',
    'MoveSpeed', 'CriticalChance', 'CriticalDamage', 'HealthRegen'
);

-- 기획 데이터 ------------------------------------------------------------

-- 초기 수치. 행은 하나만 둔다
create table public.game_settings (
    id boolean primary key default true check (id),
    max_tear_gauge integer not null check (max_tear_gauge > 0),
    looty_max_health double precision not null check (looty_max_health > 0),
    looty_attack_power double precision not null check (looty_attack_power >= 0),
    looty_move_speed double precision not null check (looty_move_speed >= 0)
);

create table public.bundle_drop_rates (
    grade public.bundle_grade primary key,
    weight integer not null check (weight >= 0)
);

create table public.items (
    id text primary key,
    name text not null,
    grade public.bundle_grade not null,
    price integer not null check (price >= 0)
);

create table public.upgrade_specs (
    type public.upgrade_type not null,
    stage integer not null check (stage > 0),
    level integer not null check (level > 0),
    cost bigint not null check (cost >= 0),
    -- 해금 조건이 없으면 셋 다 null
    unlock_type public.upgrade_type,
    unlock_stage integer,
    unlock_level integer,
    effect public.upgrade_effect not null,
    -- ItemValue, BundleWeight에서만 쓴다
    grade public.bundle_grade,
    value double precision not null,
    combat_effect public.upgrade_combat_effect not null default 'None',
    combat_value double precision not null default 0,
    primary key (type, stage, level),
    check (num_nulls(unlock_type, unlock_stage, unlock_level) in (0, 3)),
    check ((effect in ('ItemValue', 'BundleWeight')) = (grade is not null))
);

-- 플레이어 ---------------------------------------------------------------

-- 이메일과 비밀번호 해시는 auth.users에 있고, 여기에는 계정마다 이어지는 진행도를 둔다
create table public.players (
    id uuid primary key references auth.users (id) on delete cascade,
    gold bigint not null default 0 check (gold >= 0),
    accumulated_gold bigint not null default 0 check (accumulated_gold >= 0),
    -- 초
    play_time double precision not null default 0 check (play_time >= 0),
    skill_point integer not null default 0 check (skill_point >= 0),
    -- 종류별로 강화를 산 횟수
    weapon_upgrades integer not null default 0 check (weapon_upgrades >= 0),
    helmet_upgrades integer not null default 0 check (helmet_upgrades >= 0),
    ring_upgrades integer not null default 0 check (ring_upgrades >= 0),
    amulet_upgrades integer not null default 0 check (amulet_upgrades >= 0),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create function public.set_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

create trigger players_set_updated_at before update on public.players
for each row execute function public.set_updated_at();

-- 가입하면 플레이어 행을 함께 만든다
create function public.create_player() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
    insert into public.players (id) values (new.id);
    return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
for each row execute function public.create_player();

revoke execute on function public.set_updated_at() from public, anon, authenticated;
revoke execute on function public.create_player() from public, anon, authenticated;

-- 권한 -------------------------------------------------------------------

alter table public.game_settings enable row level security;
alter table public.bundle_drop_rates enable row level security;
alter table public.items enable row level security;
alter table public.upgrade_specs enable row level security;
alter table public.players enable row level security;

revoke all on public.game_settings, public.bundle_drop_rates, public.items, public.upgrade_specs, public.players
from anon, authenticated;

-- 기획 데이터는 누구나 읽기만 한다. 수정은 대시보드에서 한다
grant select on public.game_settings, public.bundle_drop_rates, public.items, public.upgrade_specs
to anon, authenticated;

create policy "read game_settings" on public.game_settings for select to anon, authenticated using (true);
create policy "read bundle_drop_rates" on public.bundle_drop_rates for select to anon, authenticated using (true);
create policy "read items" on public.items for select to anon, authenticated using (true);
create policy "read upgrade_specs" on public.upgrade_specs for select to anon, authenticated using (true);

-- 플레이어는 자기 진행도만 읽고 고친다
grant select on public.players to authenticated;
grant update (
    gold, accumulated_gold, play_time, skill_point,
    weapon_upgrades, helmet_upgrades, ring_upgrades, amulet_upgrades
) on public.players to authenticated;

create policy "read own player" on public.players for select to authenticated
using ((select auth.uid()) = id);
create policy "update own player" on public.players for update to authenticated
using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
