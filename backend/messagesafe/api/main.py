"""The API application.

Run: make api, then open http://localhost:8000/docs
"""

import base64
import hashlib
import time
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import APIRouter, FastAPI, Request
from fastapi.openapi.docs import get_swagger_ui_html
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text
from sqlalchemy.orm import Session

from . import errors, schemas, scoring
from .db import Db, get_engine
from .routers import audit_log, auth, cases, lab, messages, rules, runs


@asynccontextmanager
async def lifespan(app: FastAPI):
    with Session(get_engine()) as db:  # score the simulation messages now, so the first run is fast
        scoring.pool_for(db, scoring.current_revision(db))
    yield


app = FastAPI(
    title="MessageSafe API",
    version="1.0",
    description="Screens messages for spam and warns about signs of a scam. It never sends messages and never says that a message IS a scam.",
    docs_url=None, redoc_url=None, openapi_url="/api/openapi.json", lifespan=lifespan,
)
errors.install(app)


# An answer is data, never a page: a browser must not run it, guess another type or show it inside another site.
ONLY_DATA = {"Content-Security-Policy": "default-src 'none'; frame-ancestors 'none'", "X-Content-Type-Options": "nosniff",
             "X-Frame-Options": "DENY", "Referrer-Policy": "same-origin"}


@app.middleware("http")
async def common_headers(request: Request, call_next):
    started = time.perf_counter()
    response = await call_next(request)
    if request.url.path.startswith("/api/"):
        response.headers["Cache-Control"] = "no-store"  # answers may contain message text
        response.headers["Server-Timing"] = f"app;dur={(time.perf_counter() - started) * 1000:.1f}"
    for name, value in ONLY_DATA.items():
        response.headers.setdefault(name, value)
    return response


api = APIRouter(prefix="/api/v1")
for module in (auth, messages, cases, runs, lab, rules, audit_log):
    api.include_router(module.router, responses={422: {"model": schemas.Problem}})


@api.get("/health", tags=["health"])
def health(db: Db) -> dict[str, str]:
    db.execute(text("SELECT 1"))
    return {"status": "ok"}


app.include_router(api)
# The files of the /docs page are part of the project, so it also works without internet.
app.mount("/docs/files", StaticFiles(directory=Path(__file__).parent / "swagger"))


@app.get("/docs", include_in_schema=False)
def docs():
    page = get_swagger_ui_html(openapi_url=app.openapi_url, title="MessageSafe API", swagger_js_url="/docs/files/swagger-ui-bundle.js",
                               swagger_css_url="/docs/files/swagger-ui.css", swagger_favicon_url="data:,", swagger_ui_parameters={"persistAuthorization": False})
    script = page.body.split(b"<script>")[1].split(b"</script>")[0]  # starts the page; its hash allows this script and no other
    code = base64.b64encode(hashlib.sha256(script).digest()).decode()
    page.headers["Content-Security-Policy"] = (f"default-src 'self'; script-src 'self' 'sha256-{code}'; style-src 'self' 'unsafe-inline'; "
                                               "img-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'")
    return page
