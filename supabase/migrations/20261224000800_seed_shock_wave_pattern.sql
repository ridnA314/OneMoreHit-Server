-- 'ShockWave'를 모르는 예전 서버는 이 행을 읽지 못해 /game-data가 실패한다. 서버를 먼저 배포한 뒤에 실행한다.
-- hit_range는 파동이 끝까지 퍼진 반경이다. 전장의 가로가 16칸이라 8보다 작아야 피할 자리가 남는다
insert into public.boss_patterns
    (pattern, damage_multiplier, min_range, max_range, hit_range, windup, cooldown, weight, break_hits, groggy_duration)
values
    ('ShockWave', 3, 0, 6.5, 6.5, 0, 18, 25, 10, 2.4);
