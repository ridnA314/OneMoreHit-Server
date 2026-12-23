-- 환생과 스킬 트리 ------------------------------------------------------------

-- 이름과 순서는 Unity의 SkillType과 맞춘다. players.skills에 순서를 저장하므로 새 스킬은 맨 뒤에만 추가한다
create type public.skill_type as enum (
    'MaxHealth', 'AttackPower', 'HolyAttack', 'Revive',
    'FairyCount', 'FairySpeed', 'SweepOpen', 'AutoOpen', 'SweepSell', 'AutoSell',
    'ItemValue', 'StartGold', 'GlitchBundle', 'HolyBundle', 'FarmingTime'
);

create table public.skill_specs (
    type public.skill_type not null,
    -- 사고 나면 되는 레벨
    level integer not null check (level > 0),
    -- 환생 포인트
    cost integer not null check (cost >= 0),
    -- 그 레벨의 총 수치. 레벨끼리 더하지 않는다. 비율은 0.02처럼 쓰고, 켜고 끄기만 하는 스킬은 1이다
    value double precision not null check (value >= 0),
    primary key (type, level)
);

insert into public.skill_specs (type, level, cost, value)
values
    ('MaxHealth', 1, 1, 100), ('MaxHealth', 2, 2, 200), ('MaxHealth', 3, 3, 300),
    ('MaxHealth', 4, 4, 400), ('MaxHealth', 5, 5, 500),
    ('AttackPower', 1, 2, 5), ('AttackPower', 2, 3, 10), ('AttackPower', 3, 4, 15),
    ('AttackPower', 4, 6, 20), ('AttackPower', 5, 8, 25),
    ('HolyAttack', 1, 3, 0.02), ('HolyAttack', 2, 4, 0.04), ('HolyAttack', 3, 6, 0.06), ('HolyAttack', 4, 8, 0.08),
    -- 되살아날 때의 체력 비율
    ('Revive', 1, 10, 0.5),
    ('FairyCount', 1, 2, 1), ('FairyCount', 2, 5, 2), ('FairyCount', 3, 9, 3),
    -- 요정 하나가 때리는 간격(초). 배우기 전에는 3초다
    ('FairySpeed', 1, 2, 2.5), ('FairySpeed', 2, 3, 2), ('FairySpeed', 3, 5, 1.5), ('FairySpeed', 4, 8, 1),
    ('SweepOpen', 1, 3, 1),
    ('AutoOpen', 1, 8, 1),
    ('SweepSell', 1, 3, 1),
    ('AutoSell', 1, 8, 1),
    ('ItemValue', 1, 2, 0.5), ('ItemValue', 2, 3, 1), ('ItemValue', 3, 5, 1.5), ('ItemValue', 4, 7, 2),
    ('StartGold', 1, 1, 50), ('StartGold', 2, 2, 200), ('StartGold', 3, 4, 1000),
    ('GlitchBundle', 1, 2, 0.02), ('GlitchBundle', 2, 3, 0.04), ('GlitchBundle', 3, 5, 0.08), ('GlitchBundle', 4, 8, 0.16),
    ('HolyBundle', 1, 3, 0.01), ('HolyBundle', 2, 4, 0.02), ('HolyBundle', 3, 6, 0.04), ('HolyBundle', 4, 9, 0.08),
    -- 초
    ('FarmingTime', 1, 3, 20), ('FarmingTime', 2, 5, 40), ('FarmingTime', 3, 8, 60);

alter table public.skill_specs enable row level security;
revoke all on public.skill_specs from anon, authenticated;
grant select on public.skill_specs to anon, authenticated;
create policy "read skill_specs" on public.skill_specs for select to anon, authenticated using (true);

alter table public.players
    -- 배운 스킬의 목록. [{"type": 0, "level": 1}]
    add column skills jsonb not null default '[]'::jsonb check (jsonb_typeof(skills) = 'array'),
    -- 환생 포인트를 정산하고 아직 새 회차를 시작하지 않았으면 true
    add column is_rebirthing boolean not null default false;

grant update (skills, is_rebirthing) on public.players to authenticated;
