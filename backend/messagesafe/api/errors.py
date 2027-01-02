"""Errors as the apps see them: {"code": "...", "detail": "..."}.

The code is stable, so an app can translate it. The detail is readable English.
"""

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse


class ApiError(Exception):
    def __init__(self, status: int, code: str, detail: str, headers: dict[str, str] | None = None):
        self.status, self.code, self.detail, self.headers = status, code, detail, headers


def not_found(what: str) -> ApiError:
    return ApiError(404, "not_found", f"{what} not found.")


def install(app: FastAPI) -> None:
    @app.exception_handler(ApiError)
    def api_error(request: Request, error: ApiError) -> JSONResponse:
        return JSONResponse({"code": error.code, "detail": error.detail}, error.status, error.headers)

    @app.exception_handler(RequestValidationError)
    def invalid_input(request: Request, error: RequestValidationError) -> JSONResponse:
        # The default answer repeats the input. Leave it out, because the input may be a private message.
        problems = [(".".join(str(part) for part in e["loc"][1:]), e["msg"].removeprefix("Value error, ")) for e in error.errors()]
        detail = "; ".join(f"{field}: {message}" if field else message for field, message in problems)
        return JSONResponse({"code": "invalid_input", "detail": detail}, 422)
