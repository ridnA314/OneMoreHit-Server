-- 'RetreatShot'을 모르는 예전 서버는 이 행을 읽지 못해 /game-data가 실패한다. 서버를 먼저 배포한 뒤에 실행한다.
-- hit_range는 마법탄이 날아가는 거리다. weight는 비율로 쓰지 않고, 0으로 두면 이 패턴을 쓰지 않는다
insert into public.boss_patterns
    (pattern, damage_multiplier, min_range, max_range, hit_range, windup, cooldown, weight, close_duration)
values
    ('RetreatShot', 1.5, 0, 3, 14, 0, 10, 1, 4);
