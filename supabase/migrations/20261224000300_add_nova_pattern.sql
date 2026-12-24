-- 마왕의 발악 ----------------------------------------------------------------

-- 새 enum 값은 추가한 트랜잭션 안에서 쓸 수 없어서, 패턴의 수치는 다음 파일에서 넣는다
alter type public.boss_pattern_type add value 'Nova';

alter table public.boss_patterns
    -- 마왕의 남은 체력 비율이 이 값 이하일 때만 고른다. 0이면 체력과 상관없이 고른다
    add column health_threshold double precision not null default 0
        check (health_threshold >= 0 and health_threshold <= 1);
