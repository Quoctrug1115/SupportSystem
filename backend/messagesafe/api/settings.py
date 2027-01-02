"""Settings from environment variables or the .env file in the project folder."""

from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import URL

from ..paths import ROOT


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=ROOT / ".env", env_file_encoding="utf-8", extra="ignore")

    postgres_host: str = "127.0.0.1"
    postgres_port: int = 5434
    postgres_user: str = "messagesafe"
    postgres_db: str = "messagesafe"
    postgres_password: str

    jwt_secret: str = Field(min_length=32)
    demo_password: str = Field(min_length=8)

    https_bind: str = "127.0.0.1"  # used by local.py and docker-compose.yml, see .env.example

    access_minutes: int = 15
    session_days: int = 7

    @property
    def database_url(self) -> URL:
        return URL.create("postgresql+psycopg", self.postgres_user, self.postgres_password,
                          self.postgres_host, self.postgres_port, self.postgres_db)


@lru_cache
def get_settings() -> Settings:
    return Settings()
