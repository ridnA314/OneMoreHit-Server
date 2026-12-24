-- 조작 안내 ----------------------------------------------------------------

-- 게임에 처음 들어가면 뜨는 조작 안내를 확인했는지. 진행도가 아니므로 새로 시작해도 남는다
alter table public.players add column is_guide_seen boolean not null default false;

grant update (is_guide_seen) on public.players to authenticated;

-- 새로 시작하기 --------------------------------------------------------------

grant delete on public.play_runs to authenticated;
create policy "delete own play_runs" on public.play_runs for delete to authenticated
using ((select auth.uid()) = player_id);

-- 진행도를 처음 가입한 때로 되돌린다. 회차가 1부터 다시 시작해 예전 기록과 섞이므로 플레이 기록도 함께 지운다.
-- 부른 사람의 권한으로 실행되어, 남의 id를 넣으면 RLS에 걸려 아무것도 바뀌지 않는다.
-- players에 진행도 컬럼을 추가하면 여기에도 넣는다
create function public.restart_player(target_id uuid) returns setof public.players
language sql set search_path = '' as $$
    delete from public.play_runs where player_id = target_id;

    update public.players
    set gold = default,
        accumulated_gold = default,
        play_time = default,
        skill_point = default,
        weapon_upgrades = default,
        helmet_upgrades = default,
        ring_upgrades = default,
        amulet_upgrades = default,
        cape_upgrades = default,
        codex = default,
        run_count = default,
        run_time = default,
        total_upgrades = default,
        total_clicks = default,
        skills = default,
        is_rebirthing = default
    where id = target_id
    returning *;
$$;

revoke execute on function public.restart_player(uuid) from public, anon;
grant execute on function public.restart_player(uuid) to authenticated;
