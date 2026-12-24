-- 'Nova'를 모르는 예전 서버는 이 행을 읽지 못해 /game-data가 실패한다. 서버를 먼저 배포한 뒤에 실행한다.
-- hit_range는 빔의 길이다
insert into public.boss_patterns
    (pattern, damage_multiplier, min_range, max_range, hit_range, windup, cooldown, weight, health_threshold)
values
    ('Nova', 3, 0, 7, 5.5, 1, 15, 40, 0.3);
