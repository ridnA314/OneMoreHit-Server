-- 용사의 망토 --------------------------------------------------------------

-- 새 enum 값은 추가한 트랜잭션 안에서 쓸 수 없어서, 강화 수치는 다음 파일에서 넣는다
alter type public.upgrade_type add value 'Cape';
alter type public.upgrade_effect add value 'ItemCount';

alter table public.players
    add column cape_upgrades integer not null default 0 check (cape_upgrades >= 0);

grant update (cape_upgrades) on public.players to authenticated;
