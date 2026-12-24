-- 마왕의 백스텝 투사체 --------------------------------------------------------

-- 새 enum 값은 추가한 트랜잭션 안에서 쓸 수 없어서, 패턴의 수치는 다음 파일에서 넣는다
alter type public.boss_pattern_type add value 'RetreatShot';

alter table public.boss_patterns
    -- 용사가 max_range 안에 이만큼(초) 붙어 있어야 쓴다. 조건이 차면 가중치와 상관없이 먼저 고른다. 0이면 따지지 않는다
    add column close_duration double precision not null default 0 check (close_duration >= 0);
