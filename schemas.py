"""Unity와 주고받는 데이터. 필드 이름은 Unity의 JsonUtility에 맞춰 PascalCase로 나간다."""

from enum import IntEnum
from typing import Annotated
from uuid import UUID

from pydantic import BaseModel, BeforeValidator, ConfigDict, Field
from pydantic.alias_generators import to_pascal

BIGINT_MAX = 2**63 - 1
INT_MAX = 2**31 - 1


class ApiModel(BaseModel):
    model_config = ConfigDict(alias_generator=to_pascal, populate_by_name=True, allow_inf_nan=False)


# DB에는 이름으로 저장하고, Unity에는 enum 순서대로 숫자로 보낸다.
# 순서는 Unity의 같은 이름 enum과 맞춘다
class BundleGrade(IntEnum):
    Common = 0
    Rare = 1
    Epic = 2
    Legendary = 3
    Mythic = 4


class UpgradeType(IntEnum):
    Weapon = 0
    Helmet = 1
    Ring = 2
    Amulet = 3
    Cape = 4


class UpgradeEffect(IntEnum):
    TearGaugeReduction = 0
    ItemValue = 1
    BundleWeight = 2
    BundleCount = 3
    ItemCount = 4


class BossPatternType(IntEnum):
    Attack = 0
    Stomp = 1
    MeteorFall = 2
    Breaker = 3
    Nova = 4
    ShockWave = 5
    RetreatShot = 6


# players.skills에 숫자로 저장하므로 새 스킬은 맨 뒤에만 추가한다
class SkillType(IntEnum):
    MaxHealth = 0
    AttackPower = 1
    HolyAttack = 2
    Revive = 3
    FairyCount = 4
    FairySpeed = 5
    SweepOpen = 6
    AutoOpen = 7
    SweepSell = 8
    AutoSell = 9
    ItemValue = 10
    StartGold = 11
    GlitchBundle = 12
    HolyBundle = 13
    FarmingTime = 14
    SweepAttack = 15


# 대장장이 리벳이 말하는 상황
class RivetSituation(IntEnum):
    GreetAffordable = 0
    GreetPoor = 1
    Purchased = 2
    Completed = 3
    AllCompleted = 4
    NotEnoughGold = 5
    Tapped = 6
    Locked = 7


# 환생 화면의 여신이 말하는 상황
class GoddessSituation(IntEnum):
    GreetAffordable = 0
    GreetPoor = 1
    Learned = 2
    Upgraded = 3
    Completed = 4
    AllCompleted = 5
    NotEnoughPoint = 6
    Locked = 7
    Reset = 8
    Tapped = 9


class PlayRunResult(IntEnum):
    Playing = 0
    GameOver = 1
    GameClear = 2


# "None"은 파이썬 예약어라 함수형으로 만든다
UpgradeCombatEffect = IntEnum(
    "UpgradeCombatEffect",
    [
        "None",
        "Damage",
        "MaxHealth",
        "DamageReduction",
        "HeadbuttDamage",
        "HeadbuttKnockback",
        "MoveSpeed",
        "CriticalChance",
        "CriticalDamage",
        "HealthRegen",
    ],
    start=0,
)


def by_name(enum: type[IntEnum]) -> BeforeValidator:
    return BeforeValidator(lambda value: enum[value] if isinstance(value, str) else value)


# ---- 계정 ----


class Credentials(ApiModel):
    email: str = Field(max_length=254)
    password: str = Field(max_length=128)


class RefreshRequest(ApiModel):
    refresh_token: str


class AccountResponse(ApiModel):
    id: UUID
    email: str


class SessionResponse(ApiModel):
    id: UUID
    email: str
    access_token: str
    refresh_token: str


# ---- 플레이어 진행도 ----


# 한 번이라도 얻은 아이템 한 종류의 도감 기록. players.codex에 목록으로 저장한다
class CodexRecord(ApiModel):
    item_id: str = Field(max_length=64)
    is_first_claimed: bool
    # 이번 회차에 얻은 횟수와, 보상을 받은 가장 높은 횟수
    count: int = Field(ge=0, le=INT_MAX)
    claimed_count: int = Field(ge=0, le=INT_MAX)


# 배운 스킬 하나. players.skills에 목록으로 저장한다
class SkillRecord(ApiModel):
    type: SkillType
    level: int = Field(ge=1, le=INT_MAX)


class PlayerProgress(ApiModel):
    gold: int = Field(ge=0, le=BIGINT_MAX)
    accumulated_gold: int = Field(ge=0, le=BIGINT_MAX)
    play_time: float = Field(ge=0)
    skill_point: int = Field(ge=0, le=INT_MAX)
    weapon_upgrades: int = Field(ge=0, le=INT_MAX)
    helmet_upgrades: int = Field(ge=0, le=INT_MAX)
    ring_upgrades: int = Field(ge=0, le=INT_MAX)
    amulet_upgrades: int = Field(ge=0, le=INT_MAX)
    # 도감이 없는 예전 클라이언트는 이 값을 보내지 않는다
    codex: list[CodexRecord] = Field(default=[], max_length=500)
    # 마왕전이 없는 예전 클라이언트는 아래 값을 보내지 않는다
    run_count: int = Field(default=1, ge=1, le=INT_MAX)
    run_time: float = Field(default=0, ge=0)
    total_upgrades: int = Field(default=0, ge=0, le=INT_MAX)
    total_clicks: int = Field(default=0, ge=0, le=BIGINT_MAX)
    # 용사의 망토가 없는 예전 클라이언트는 이 값을 보내지 않는다
    cape_upgrades: int = Field(default=0, ge=0, le=INT_MAX)
    # 환생이 없는 예전 클라이언트는 아래 값을 보내지 않는다
    skills: list[SkillRecord] = Field(default=[], max_length=100)
    is_rebirthing: bool = False
    # 조작 안내가 없는 예전 클라이언트는 이 값을 보내지 않는다
    is_guide_seen: bool = False


# ---- 플레이 기록 ----


# 밸런스 조정에 쓸 플레이 기록을 제공할지에 대한 답
class PlayLogConsent(ApiModel):
    is_agreed: bool
    # 답한 동의서의 버전
    version: int = Field(ge=1, le=INT_MAX)


class UpgradePurchase(ApiModel):
    type: UpgradeType
    stage: int = Field(ge=1, le=INT_MAX)
    level: int = Field(ge=1, le=INT_MAX)
    cost: int = Field(ge=0, le=BIGINT_MAX)
    # 산 때의 파밍 시간(초)
    time: float = Field(ge=0)


# 어느 시점까지의 누적값
class PlayRunSample(ApiModel):
    time: float = Field(ge=0)
    earned_gold: int = Field(ge=0, le=BIGINT_MAX)
    clicks: int = Field(ge=0, le=BIGINT_MAX)
    opened_bundles: int = Field(ge=0, le=INT_MAX)
    sold_items: int = Field(ge=0, le=INT_MAX)


# 한 회차의 기록. 필드의 뜻은 play_runs 테이블에 적혀 있다
class PlayRun(ApiModel):
    run_count: int = Field(ge=1, le=INT_MAX)
    app_version: str = Field(max_length=32)
    result: Annotated[PlayRunResult, by_name(PlayRunResult)]
    recorded_from: float = Field(ge=0)
    farming_time: float = Field(ge=0)
    earned_gold: int = Field(ge=0, le=BIGINT_MAX)
    clicks: int = Field(ge=0, le=BIGINT_MAX)
    spawned_bundles: int = Field(ge=0, le=INT_MAX)
    opened_bundles: int = Field(ge=0, le=INT_MAX)
    sold_items: int = Field(ge=0, le=INT_MAX)
    skills: list[SkillRecord] = Field(max_length=100)
    purchases: list[UpgradePurchase] = Field(max_length=1000)
    timeline: list[PlayRunSample] = Field(max_length=2000)
    boss_tries: int = Field(ge=0, le=INT_MAX)
    boss_time: float = Field(ge=0)
    boss_health: float = Field(ge=0)
    boss_max_health: float = Field(ge=0)
    looty_health: float = Field(ge=0)
    looty_max_health: float = Field(ge=0)


class PlayLog(ApiModel):
    is_agreed: bool
    # 답한 동의서의 버전. 0이면 아직 답하지 않았다
    consent_version: int
    # 이번 회차의 기록. 아직 없으면 null
    run: PlayRun | None


# ---- 기획 데이터 ----


class LootyStatus(ApiModel):
    max_health: float
    attack_power: float
    move_speed: float


class BundleDropRate(ApiModel):
    grade: Annotated[BundleGrade, by_name(BundleGrade)]
    weight: int


class ItemData(ApiModel):
    id: str
    name: str
    description: str
    grade: Annotated[BundleGrade, by_name(BundleGrade)]
    price: int


class UpgradeCondition(ApiModel):
    type: Annotated[UpgradeType, by_name(UpgradeType)] = UpgradeType.Weapon
    # 0이면 조건이 없다
    stage: int = 0
    level: int = 0


class UpgradeSpec(ApiModel):
    type: Annotated[UpgradeType, by_name(UpgradeType)]
    stage: int
    level: int
    cost: int
    unlock_condition: UpgradeCondition
    effect: Annotated[UpgradeEffect, by_name(UpgradeEffect)]
    grade: Annotated[BundleGrade, by_name(BundleGrade)]
    value: float
    combat_effect: Annotated[UpgradeCombatEffect, by_name(UpgradeCombatEffect)]
    combat_value: float

    @classmethod
    def from_row(cls, row: dict) -> UpgradeSpec:
        condition = UpgradeCondition()
        if row["unlock_type"] is not None:
            condition = UpgradeCondition(
                type=row["unlock_type"], stage=row["unlock_stage"], level=row["unlock_level"]
            )

        # Unity 쪽 Grade는 null을 못 담으므로, 등급을 쓰지 않는 효과는 첫 등급으로 채운다
        return cls.model_validate(
            {**row, "unlock_condition": condition, "grade": row["grade"] or BundleGrade.Common}
        )


# required_count가 1이면 최초 획득 보상
class CodexReward(ApiModel):
    required_count: int
    skill_point: int


# value는 그 레벨의 총 수치다
class SkillSpec(ApiModel):
    type: Annotated[SkillType, by_name(SkillType)]
    level: int
    cost: int
    value: float


class BossStatus(ApiModel):
    max_health: float
    attack_power: float
    move_speed: float
    action_interval: float


class BossPattern(ApiModel):
    pattern: Annotated[BossPatternType, by_name(BossPatternType)]
    damage_multiplier: float
    min_range: float
    max_range: float
    hit_range: float
    windup: float
    cooldown: float
    weight: int
    health_threshold: float
    break_hits: int
    groggy_duration: float
    close_duration: float


# 한 상황에 행이 여럿이면 Unity가 그중 하나를 무작위로 고른다
class RivetSpeech(ApiModel):
    situation: Annotated[RivetSituation, by_name(RivetSituation)]
    line: str


class GoddessSpeech(ApiModel):
    situation: Annotated[GoddessSituation, by_name(GoddessSituation)]
    line: str


class GameData(ApiModel):
    max_tear_gauge: int
    farming_time_limit: float
    boss_time_limit: float
    looty: LootyStatus
    drop_rates: list[BundleDropRate]
    items: list[ItemData]
    specs: list[UpgradeSpec]
    codex_rewards: list[CodexReward]
    boss: BossStatus
    boss_patterns: list[BossPattern]
    skill_specs: list[SkillSpec]
    rivet_speeches: list[RivetSpeech]
    goddess_speeches: list[GoddessSpeech]
