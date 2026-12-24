-- 요정 소환의 최대 레벨을 3에서 4로 올린다. 이미 있는 스킬의 행이라 예전 서버도 그대로 읽는다
insert into public.skill_specs (type, level, cost, value)
values ('FairyCount', 4, 14, 4);
