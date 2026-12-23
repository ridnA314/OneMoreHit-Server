-- 'Cape'를 모르는 예전 서버는 이 행을 읽지 못해 /game-data가 실패한다. 서버를 먼저 배포한 뒤에 실행한다
insert into public.upgrade_specs
    (type, stage, level, cost, effect, value)
values
    ('Cape', 1, 1, 5000, 'ItemCount', 1),
    ('Cape', 1, 2, 50000, 'ItemCount', 1),
    ('Cape', 1, 3, 500000, 'ItemCount', 1);
