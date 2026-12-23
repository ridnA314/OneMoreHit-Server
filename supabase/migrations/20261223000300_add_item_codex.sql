-- 아이템 도감 ------------------------------------------------------------

-- 도감에 보이는 두 줄 설명
alter table public.items add column description text not null default '';

update public.items
set description = seed.description
from (values
    ('crayon', E'빨간색만 유난히 짧다.\n마몽은 망토 그리기를 좋아한다.'),
    ('ugly_doll', E'한쪽 눈이 단추인 곰 인형.\n마몽은 잘 때 꼭 이 귀를 잡는다.'),
    ('broken_helmet', E'커다란 망치 자국이 남았다.\n어디서 본 듯한 모양이다.'),
    ('worn_cloak', E'몇 번을 꿰매도 또 해진다.\n끝자락을 밟는 버릇 때문이다.'),
    ('bakery_coupon', E'도장을 열 개 모으면 컵케이크 하나.\n마지막 한 칸만 남았다.'),
    ('mended_doll', E'밤새 누군가 귀를 꿰매 주었다.\n삐뚤빼뚤하지만 제법 튼튼하다.'),
    ('iron_helmet', E'안쪽에 폭신한 천을 덧댔다.\n머리를 지켜 줄 든든한 투구다.'),
    ('silk_cloak', E'바람을 타면 멋지게 펄럭인다.\n마몽은 이걸 입고 언덕을 달린다.'),
    ('royal_gold_button', E'왕실 예복에서 떨어진 금단추.\n구멍마다 붉은 실이 조금씩 남았다.'),
    ('golden_doll', E'황금실로 짠 눈부신 곰 인형.\n오른쪽 귀만 유난히 보드랍다.'),
    ('golden_helmet', E'거울처럼 반짝이는 황금 투구.\n마몽의 뿔이 들어갈 자리는 없다.'),
    ('golden_cloak', E'금빛 무늬가 수놓인 작은 망토.\n마왕의 어릴 적 초상화에 나온다.'),
    ('forgotten_crown', E'왕관 안쪽에 글씨가 새겨져 있다.\n"마몽이 크면 꼭 물려줄 것."'),
    ('ancient_coin', E'오래전에 사라진 왕국의 동전.\n앞면의 왕은 마왕과 꼭 닮았다.'),
    ('ancient_bow', E'활시위를 살짝 튕기면\n청록빛 보석에서 노랫소리가 난다.'),
    ('flower_shoes', E'한쪽만 남은 작은 꽃신.\n다른 한 짝은 아직도 찾는 중이다.'),
    ('fallen_lightning', E'구름 사이에서 뚝 떨어진 벼락.\n손을 대면 머리카락이 쭈뼛 선다.'),
    ('phoenix_feather', E'불꽃을 닮은 새의 깃털.\n추운 밤에도 온기가 가시지 않는다.'),
    ('mythic_sword', E'용사만 뽑을 수 있다는 전설의 검.\n정작 용사는 망치가 더 좋다고 한다.'),
    ('red_cradle', E'마왕이 손수 깎아 만든 요람.\n흔들면 낮은 자장가가 들린다.')
) as seed (id, description)
where items.id = seed.id;

-- 아이템 한 종류를 required_count개 얻으면 도감에서 받는 스킬 포인트.
-- 1은 최초 획득 보상이라 모든 회차를 통틀어 한 번만 주고, 나머지는 회차마다 다시 준다
create table public.codex_rewards (
    required_count integer primary key check (required_count > 0),
    skill_point integer not null check (skill_point > 0)
);

insert into public.codex_rewards (required_count, skill_point)
values
    (1, 1),
    (5, 1),
    (20, 1),
    (100, 1);

alter table public.codex_rewards enable row level security;
revoke all on public.codex_rewards from anon, authenticated;
grant select on public.codex_rewards to anon, authenticated;
create policy "read codex_rewards" on public.codex_rewards for select to anon, authenticated using (true);

-- 한 번이라도 얻은 아이템의 도감 기록 목록. 모양은 서버의 CodexRecord와 같다.
-- 스킬 포인트와 수령 기록이 한 번에 저장되도록 players에 둔다
alter table public.players
    add column codex jsonb not null default '[]' check (jsonb_typeof(codex) = 'array');

grant update (codex) on public.players to authenticated;
