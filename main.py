import asyncio
from contextlib import asynccontextmanager
from typing import Annotated
from uuid import UUID

from fastapi import Depends, FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from schemas import (
    AccountResponse,
    BossPattern,
    BossStatus,
    BundleDropRate,
    CodexReward,
    Credentials,
    GameData,
    GoddessSpeech,
    ItemData,
    LootyStatus,
    PlayerProgress,
    PlayLog,
    PlayLogConsent,
    PlayRun,
    RefreshRequest,
    RivetSpeech,
    SessionResponse,
    SkillSpec,
    UpgradeSpec,
)
from supabase_client import ApiError, SupabaseClient, service_unavailable


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.supabase = SupabaseClient()
    yield
    await app.state.supabase.close()


app = FastAPI(title="OneMoreHit", lifespan=lifespan)

# 웹 빌드는 브라우저가 출처를 검사한다. itch.io 게임은 itch.zone에서 실행되고, localhost는 Unity의 Build And Run이 쓴다
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"https://([a-z0-9-]+\.)*itch\.zone|http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["GET", "POST", "PUT"],
    allow_headers=["Authorization", "Content-Type"],
)


@app.exception_handler(ApiError)
async def handle_api_error(_: Request, error: ApiError) -> JSONResponse:
    return JSONResponse({"Code": error.code}, error.status)


@app.exception_handler(RequestValidationError)
async def handle_validation_error(_: Request, error: RequestValidationError) -> JSONResponse:
    # 기본 응답은 비밀번호 같은 입력값을 되돌려 보내므로 위치와 이유만 남긴다
    details = [{"Field": ".".join(map(str, e["loc"])), "Message": e["msg"]} for e in error.errors()]
    return JSONResponse({"Code": "InvalidRequest", "Details": details}, 422)


def get_supabase(request: Request) -> SupabaseClient:
    return request.app.state.supabase


def get_token(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(HTTPBearer(auto_error=False))],
) -> str:
    if credentials is None:
        raise ApiError(401, "SessionExpired")
    return credentials.credentials


Supabase = Annotated[SupabaseClient, Depends(get_supabase)]
Token = Annotated[str, Depends(get_token)]


def to_session(body: dict) -> SessionResponse:
    return SessionResponse(
        id=body["user"]["id"],
        email=body["user"]["email"],
        access_token=body["access_token"],
        refresh_token=body["refresh_token"],
    )


@app.post("/auth/register", status_code=201)
async def register(credentials: Credentials, supabase: Supabase) -> AccountResponse:
    user = await supabase.sign_up(credentials.email, credentials.password)
    return AccountResponse(id=user["id"], email=user["email"])


@app.post("/auth/login")
async def log_in(credentials: Credentials, supabase: Supabase) -> SessionResponse:
    return to_session(await supabase.sign_in(credentials.email, credentials.password))


@app.post("/auth/refresh")
async def refresh(body: RefreshRequest, supabase: Supabase) -> SessionResponse:
    return to_session(await supabase.refresh(body.refresh_token))


@app.post("/auth/logout", status_code=204)
async def log_out(token: Token, supabase: Supabase) -> None:
    await supabase.sign_out(token)


@app.get("/game-data")
async def get_game_data(supabase: Supabase) -> GameData:
    (
        settings,
        drop_rates,
        items,
        specs,
        codex_rewards,
        boss,
        boss_patterns,
        skill_specs,
        rivet_speeches,
        goddess_speeches,
    ) = await asyncio.gather(
        supabase.select("game_settings"),
        supabase.select("bundle_drop_rates", {"order": "grade"}),
        supabase.select("items", {"order": "grade,id"}),
        supabase.select("upgrade_specs", {"order": "type,stage,level"}),
        supabase.select("codex_rewards", {"order": "required_count"}),
        supabase.select("boss_status"),
        supabase.select("boss_patterns", {"order": "pattern"}),
        supabase.select("skill_specs", {"order": "type,level"}),
        supabase.select("rivet_speeches", {"order": "situation,id"}),
        supabase.select("goddess_speeches", {"order": "situation,id"}),
    )

    # 비어 있는 기획 데이터로 게임이 시작되지 않게 한다. 대사는 비어 있어도 게임을 할 수 있어 검사하지 않는다
    tables = (settings, drop_rates, items, specs, codex_rewards, boss, boss_patterns, skill_specs)
    if not all(tables):
        raise service_unavailable()

    return GameData(
        max_tear_gauge=settings[0]["max_tear_gauge"],
        farming_time_limit=settings[0]["farming_time_limit"],
        boss_time_limit=settings[0]["boss_time_limit"],
        looty=LootyStatus(
            max_health=settings[0]["looty_max_health"],
            attack_power=settings[0]["looty_attack_power"],
            move_speed=settings[0]["looty_move_speed"],
        ),
        drop_rates=[BundleDropRate.model_validate(row) for row in drop_rates],
        items=[ItemData.model_validate(row) for row in items],
        specs=[UpgradeSpec.from_row(row) for row in specs],
        codex_rewards=[CodexReward.model_validate(row) for row in codex_rewards],
        boss=BossStatus.model_validate(boss[0]),
        boss_patterns=[BossPattern.model_validate(row) for row in boss_patterns],
        skill_specs=[SkillSpec.model_validate(row) for row in skill_specs],
        rivet_speeches=[RivetSpeech.model_validate(row) for row in rivet_speeches],
        goddess_speeches=[GoddessSpeech.model_validate(row) for row in goddess_speeches],
    )


# 남의 id를 넣으면 RLS에 걸려 행이 나오지 않으므로 없는 플레이어와 똑같이 404가 된다
@app.get("/players/{player_id}/progress")
async def get_progress(player_id: UUID, token: Token, supabase: Supabase) -> PlayerProgress:
    return to_progress(await supabase.select("players", {"id": f"eq.{player_id}"}, token))


@app.put("/players/{player_id}/progress")
async def save_progress(
    player_id: UUID, progress: PlayerProgress, token: Token, supabase: Supabase
) -> PlayerProgress:
    # 요청에 없는 값은 저장된 값을 그대로 둔다
    values = progress.model_dump(exclude_unset=True)
    rows = await supabase.update("players", {"id": f"eq.{player_id}"}, values, token)
    return to_progress(rows)


# 진행도를 지우고 처음부터 다시 한다. 플레이 기록은 play_run_archives로 옮기고, 계정과 동의, 조작 안내를 본 기록은 남는다
@app.post("/players/{player_id}/restart")
async def restart(player_id: UUID, token: Token, supabase: Supabase) -> PlayerProgress:
    return to_progress(await supabase.rpc("restart_player", {"target_id": str(player_id)}, token))


def to_progress(rows: list[dict]) -> PlayerProgress:
    if not rows:
        raise ApiError(404, "PlayerNotFound")
    return PlayerProgress.model_validate(rows[0])


# 로그인할 때 동의 여부와 이어서 적을 이번 회차의 기록을 함께 받는다
@app.get("/players/{player_id}/play-log")
async def get_play_log(player_id: UUID, token: Token, supabase: Supabase) -> PlayLog:
    players = await supabase.select("players", {"id": f"eq.{player_id}"}, token)
    if not players:
        raise ApiError(404, "PlayerNotFound")

    player = players[0]
    runs = await supabase.select(
        "play_runs", {"player_id": f"eq.{player_id}", "run_count": f"eq.{player['run_count']}"}, token
    )
    return PlayLog(
        is_agreed=player["is_play_log_agreed"],
        consent_version=player["play_log_consent_version"],
        run=PlayRun.model_validate(runs[0]) if runs else None,
    )


# 동의하지 않는다고 답하면 DB의 트리거가 그동안의 기록을 지운다
@app.put("/players/{player_id}/play-log/consent")
async def save_play_log_consent(
    player_id: UUID, consent: PlayLogConsent, token: Token, supabase: Supabase
) -> PlayLogConsent:
    values = {"is_play_log_agreed": consent.is_agreed, "play_log_consent_version": consent.version}
    if not await supabase.update("players", {"id": f"eq.{player_id}"}, values, token):
        raise ApiError(404, "PlayerNotFound")
    return consent


# 남의 id이거나 동의하지 않은 플레이어면 RLS가 막아 403이 된다
@app.put("/players/{player_id}/play-log/run", status_code=204)
async def save_play_run(player_id: UUID, run: PlayRun, token: Token, supabase: Supabase) -> None:
    values = {**run.model_dump(), "player_id": str(player_id), "result": run.result.name}
    await supabase.upsert("play_runs", "player_id,run_count", values, token)
