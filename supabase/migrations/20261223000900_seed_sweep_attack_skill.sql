-- 훑기 타격의 비용과 수치. SweepAttack을 모르는 서버는 이 행이 있으면 /game-data가 실패하므로 서버를 먼저 배포한다
insert into public.skill_specs (type, level, cost, value)
values ('SweepAttack', 1, 3, 1);
