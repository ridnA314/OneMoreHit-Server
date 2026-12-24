"""Supabase의 Auth API와 REST API를 부르는 얇은 클라이언트.

publishable key만 쓴다. 플레이어 데이터는 로그인한 사람의 토큰으로 불러서
다른 사람의 행에 닿지 못하게 막는 일을 DB의 RLS에 맡긴다.
"""

import os

import httpx
from dotenv import load_dotenv

load_dotenv()


class ApiError(Exception):
    """Unity에 돌려줄 실패. code는 Unity의 AuthFailReason 이름과 맞춘다."""

    def __init__(self, status: int, code: str):
        super().__init__(code)
        self.status = status
        self.code = code


# Supabase Auth의 error_code를 우리 실패로 바꾼다
AUTH_ERRORS = {
    "invalid_credentials": (401, "InvalidCredentials"),
    "email_not_confirmed": (403, "EmailNotConfirmed"),
    "user_already_exists": (409, "EmailAlreadyExists"),
    "email_exists": (409, "EmailAlreadyExists"),
    "email_address_invalid": (422, "InvalidEmail"),
    "weak_password": (422, "InvalidPassword"),
}


def service_unavailable() -> ApiError:
    return ApiError(503, "ServiceUnavailable")


class SupabaseClient:
    def __init__(self) -> None:
        self._http = httpx.AsyncClient(
            base_url=os.environ["SUPABASE_URL"],
            headers={"apikey": os.environ["SUPABASE_PUBLISHABLE_KEY"]},
            timeout=8,
        )

    async def close(self) -> None:
        await self._http.aclose()

    async def sign_up(self, email: str, password: str) -> dict:
        body = await self._auth("/auth/v1/signup", {"email": email, "password": password})

        # 이메일 인증이 꺼져 있으면 세션으로, 켜져 있으면 사용자만 온다
        user = body.get("user") or body

        # 이메일 인증이 켜져 있으면 이미 가입된 이메일도 성공처럼 오고 identities만 빈다
        if not user.get("identities"):
            raise ApiError(409, "EmailAlreadyExists")
        return user

    async def sign_in(self, email: str, password: str) -> dict:
        return await self._auth(
            "/auth/v1/token", {"email": email, "password": password}, {"grant_type": "password"}
        )

    async def refresh(self, refresh_token: str) -> dict:
        try:
            return await self._auth(
                "/auth/v1/token", {"refresh_token": refresh_token}, {"grant_type": "refresh_token"}
            )
        except ApiError as error:
            if error.status == 503:
                raise
            raise ApiError(401, "SessionExpired") from error

    async def sign_out(self, token: str) -> None:
        # 이 기기의 세션만 끝낸다
        await self._send(
            "POST", "/auth/v1/logout", params={"scope": "local"}, headers=self._bearer(token)
        )

    async def select(self, table: str, params: dict | None = None, token: str | None = None) -> list[dict]:
        response = await self._send(
            "GET", f"/rest/v1/{table}", params={"select": "*", **(params or {})}, headers=self._bearer(token)
        )
        return self._rows(response)

    async def update(self, table: str, params: dict, values: dict, token: str) -> list[dict]:
        response = await self._send(
            "PATCH",
            f"/rest/v1/{table}",
            params=params,
            json=values,
            headers={**self._bearer(token), "Prefer": "return=representation"},
        )
        return self._rows(response)

    async def upsert(self, table: str, key: str, values: dict, token: str) -> None:
        response = await self._send(
            "POST",
            f"/rest/v1/{table}",
            params={"on_conflict": key},
            json=values,
            headers={**self._bearer(token), "Prefer": "resolution=merge-duplicates,return=minimal"},
        )
        if response.status_code == 401:
            raise ApiError(401, "SessionExpired")
        if response.status_code == 403:
            raise ApiError(403, "Forbidden")
        response.raise_for_status()

    async def rpc(self, function: str, values: dict, token: str) -> list[dict]:
        response = await self._send(
            "POST", f"/rest/v1/rpc/{function}", json=values, headers=self._bearer(token)
        )
        return self._rows(response)

    async def _auth(self, path: str, json: dict, params: dict | None = None) -> dict:
        response = await self._send("POST", path, json=json, params=params)
        if response.is_success:
            return response.json()

        error_code = response.json().get("error_code")
        if error_code in AUTH_ERRORS:
            raise ApiError(*AUTH_ERRORS[error_code])
        if path == "/auth/v1/token" and response.status_code == 400:
            raise ApiError(401, "InvalidCredentials")
        raise service_unavailable()

    async def _send(self, method: str, path: str, **kwargs) -> httpx.Response:
        try:
            response = await self._http.request(method, path, **kwargs)
        except httpx.HTTPError as error:
            raise service_unavailable() from error

        if response.status_code >= 500:
            raise service_unavailable()
        return response

    @staticmethod
    def _rows(response: httpx.Response) -> list[dict]:
        if response.status_code == 401:
            raise ApiError(401, "SessionExpired")
        response.raise_for_status()
        return response.json()

    @staticmethod
    def _bearer(token: str | None) -> dict:
        return {"Authorization": f"Bearer {token}"} if token else {}
