-- 새로 시작해도 플레이 기록은 남긴다 -------------------------------------------------

-- 새로 시작한 계정의 예전 플레이 기록. 회차가 1부터 다시 시작해 play_runs에 두면 덮어쓰므로 여기로 옮긴다.
-- 한 번에 옮긴 행은 restarted_at이 같다. play_runs에 컬럼을 추가하면 여기에도 추가한다
create table public.play_run_archives (
    like public.play_runs including defaults including constraints,
    restarted_at timestamptz not null,
    primary key (player_id, restarted_at, run_count),
    foreign key (player_id) references public.players (id) on delete cascade
);

-- 플레이어는 읽지도 쓰지도 못하고, 아래 두 함수만 다룬다
alter table public.play_run_archives enable row level security;
revoke all on public.play_run_archives from anon, authenticated;

-- 동의하지 않는다고 답하면 옮겨 둔 기록도 지운다
create or replace function public.apply_play_log_consent() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
    new.play_log_answered_at = now();
    if not new.is_play_log_agreed then
        delete from public.play_runs where player_id = new.id;
        delete from public.play_run_archives where player_id = new.id;
    end if;
    return new;
end;
$$;

-- 진행도를 처음 가입한 때로 되돌리고 플레이 기록을 옮긴다. 자기 id가 아니면 아무것도 바뀌지 않는다.
-- players에 진행도 컬럼을 추가하면 여기에도 넣는다
create or replace function public.restart_player(target_id uuid) returns setof public.players
language sql security definer set search_path = '' as $$
    -- 이름으로 맞춰 옮겨, 두 테이블의 컬럼 순서가 달라도 된다
    insert into public.play_run_archives
    select archive.*
    from public.play_runs as run
    cross join lateral jsonb_populate_record(
        null::public.play_run_archives, to_jsonb(run) || jsonb_build_object('restarted_at', now())
    ) as archive
    where run.player_id = target_id and run.player_id = (select auth.uid());

    delete from public.play_runs where player_id = target_id and player_id = (select auth.uid());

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
    where id = target_id and id = (select auth.uid())
    returning *;
$$;

-- 이제 함수가 옮기므로 플레이어가 직접 지울 권한은 필요 없다
drop policy "delete own play_runs" on public.play_runs;
revoke delete on public.play_runs from authenticated;
