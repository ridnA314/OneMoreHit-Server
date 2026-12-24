-- 마왕의 충격파와 그로기 ----------------------------------------------------

-- 새 enum 값은 추가한 트랜잭션 안에서 쓸 수 없어서, 패턴의 수치는 다음 파일에서 넣는다
alter type public.boss_pattern_type add value 'ShockWave';

alter table public.boss_patterns
    -- 기를 모으는 동안 이만큼 맞으면 패턴이 끊기고 그로기에 빠진다. 0이면 끊기지 않는다
    add column break_hits integer not null default 0 check (break_hits >= 0),
    -- 그로기에 빠져 무릎을 꿇고 있는 시간(초). 쓰러지고 일어나는 동작 1.6초는 더해진다
    add column groggy_duration double precision not null default 0 check (groggy_duration >= 0);
