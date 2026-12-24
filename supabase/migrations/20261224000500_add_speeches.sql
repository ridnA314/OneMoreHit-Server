-- 말풍선 대사 ----------------------------------------------------------------

-- 이름과 순서는 Unity의 RivetSituation, GoddessSituation과 맞춘다
create type public.rivet_situation as enum (
    'GreetAffordable', 'GreetPoor', 'Purchased', 'Completed', 'AllCompleted', 'NotEnoughGold', 'Tapped', 'Locked'
);
create type public.goddess_situation as enum (
    'GreetAffordable', 'GreetPoor', 'Learned', 'Upgraded', 'Completed', 'AllCompleted',
    'NotEnoughPoint', 'Locked', 'Reset', 'Tapped'
);

-- 대사 하나가 한 행이다. 한 상황에 행이 여럿이면 그중 하나를 무작위로 고르고, 없으면 그 상황에는 말하지 않는다
create table public.rivet_speeches (
    id bigint generated always as identity primary key,
    situation public.rivet_situation not null,
    line text not null check (btrim(line) <> '' and char_length(line) <= 100)
);

create table public.goddess_speeches (
    id bigint generated always as identity primary key,
    situation public.goddess_situation not null,
    line text not null check (btrim(line) <> '' and char_length(line) <= 100)
);

-- 대시보드에서 대사를 고치는 사람이 볼 설명
comment on table public.rivet_speeches is '대장장이 리벳의 말풍선 대사. 고치면 다음 로그인부터 게임에 반영된다';
comment on column public.rivet_speeches.situation is
    'GreetAffordable: 강화 화면을 열었고 살 수 있는 강화가 있다 / GreetPoor: 열었지만 살 수 있는 강화가 없다 / Purchased: 강화를 샀다 / Completed: 한 단계를 끝냈다 / AllCompleted: 모든 강화를 끝냈다 / NotEnoughGold: 골드가 모자라다 / Tapped: 리벳을 눌렀다 / Locked: 잠긴 강화를 눌렀다';
comment on column public.rivet_speeches.line is '한 줄에 12자 안팎, 두 줄까지가 알맞다. 줄을 바꿀 곳에는 줄바꿈이나 \n을 넣는다';

comment on table public.goddess_speeches is '환생 화면에 있는 여신의 말풍선 대사. 고치면 다음 로그인부터 게임에 반영된다';
comment on column public.goddess_speeches.situation is
    'GreetAffordable: 환생 화면에 들어왔고 배울 수 있는 스킬이 있다 / GreetPoor: 들어왔지만 배울 수 있는 스킬이 없다 / Learned: 스킬을 처음 배웠다 / Upgraded: 스킬의 레벨을 올렸다 / Completed: 스킬이 최대 레벨이 되었다 / AllCompleted: 모든 스킬이 최대 레벨이다 / NotEnoughPoint: 포인트가 모자라다 / Locked: 잠긴 스킬을 눌렀다 / Reset: 스킬을 초기화했다 / Tapped: 여신을 눌렀다';
comment on column public.goddess_speeches.line is '한 줄에 12자 안팎, 두 줄까지가 알맞다. 줄을 바꿀 곳에는 줄바꿈이나 \n을 넣는다';

insert into public.rivet_speeches (situation, line)
values
    ('GreetAffordable', E'손 맛 안 나지?\n내가 손봐 줄까?'),
    ('GreetAffordable', E'어서 와!\n뭐부터 두들겨 줄까?'),
    ('GreetPoor', E'어서 와!\n구경은 공짜야.'),
    ('GreetPoor', E'골드 좀 모아 오면\n끝내주게 만들어 줄게!'),
    ('Purchased', E'깡! 깡!\n훨씬 묵직해졌지?'),
    ('Purchased', E'좋았어,\n바로 써 봐!'),
    ('Purchased', E'이 맛에\n대장장이 한다니까!'),
    ('Completed', E'완벽해!\n이제 다음 단계도 만들 수 있어.'),
    ('Completed', E'이 단계는 끝!\n더 좋은 걸 만들어 볼까?'),
    ('AllCompleted', E'전부 끝냈어!\n이제 마왕도 안 무섭겠는걸?'),
    ('NotEnoughGold', E'음... 골드가\n조금 모자란데?'),
    ('NotEnoughGold', E'외상은 안 돼!'),
    ('Tapped', E'아얏!'),
    ('Tapped', E'머리는 때리지 마!'),
    ('Tapped', E'난 마몽이 아니라고!'),
    ('Locked', E'아직은 못 만들어!\n조건부터 채워 와.'),
    ('Locked', E'순서가 있는 법이야.\n앞 단계부터 끝내자!');

insert into public.goddess_speeches (situation, line)
values
    ('GreetAffordable', E'어서 와요, 용사여.\n어떤 힘을 원하나요?'),
    ('GreetAffordable', E'쓰러져도 괜찮아요.\n더 강해져서 돌아가요.'),
    ('GreetPoor', E'잠시 쉬어 가세요.\n새로운 삶이 기다려요.'),
    ('GreetPoor', E'배운 스킬은\n사라지지 않아요.'),
    ('Learned', E'새로운 힘이 깃들었어요.\n소중히 써 주세요!'),
    ('Learned', E'축하해요!\n이제 당신의 힘이에요.'),
    ('Upgraded', E'힘이 더 커졌어요.\n느껴지나요?'),
    ('Upgraded', E'좋은 선택이에요.\n마왕도 놀랄 거예요.'),
    ('Completed', E'완벽해요!\n더 가르칠 게 없네요.'),
    ('AllCompleted', E'모든 힘을 깨우쳤군요!\n이번엔 꼭 이길 거예요.'),
    ('NotEnoughPoint', E'포인트가 모자라요.\n마왕에게 더 맞서 봐요.'),
    ('NotEnoughPoint', E'아직은 줄 수 없어요.\n도감 보상도 챙겨 봐요.'),
    ('Locked', E'아직은 이른 힘이에요.\n앞 스킬부터 배워 봐요.'),
    ('Locked', E'별은 차례대로 빛나요.\n이어진 길을 따라가요.'),
    ('Reset', E'모두 되돌렸어요.\n천천히 다시 골라요.'),
    ('Reset', E'포인트를 돌려줄게요.\n이번엔 어떤 길인가요?'),
    ('Tapped', E'네, 듣고 있어요.'),
    ('Tapped', E'당신의 승리를\n기도하고 있었어요.'),
    ('Tapped', E'마몽을 너무\n울리지는 말아요...');

alter table public.rivet_speeches enable row level security;
alter table public.goddess_speeches enable row level security;
revoke all on public.rivet_speeches, public.goddess_speeches from anon, authenticated;
grant select on public.rivet_speeches, public.goddess_speeches to anon, authenticated;
create policy "read rivet_speeches" on public.rivet_speeches for select to anon, authenticated using (true);
create policy "read goddess_speeches" on public.goddess_speeches for select to anon, authenticated using (true);
