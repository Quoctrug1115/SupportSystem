"""The API for the browser tests: port 8001, with its own database and password. Your data is not touched.

Started by `make e2e`. By hand, from the backend folder: python -m tests.e2e_server
"""

import os

os.environ.update(POSTGRES_DB="messagesafe_e2e", DEMO_PASSWORD="browser-tests")

import uvicorn

from messagesafe.api.fresh_db import create_fresh_db
from messagesafe.api.main import app

if __name__ == "__main__":
    create_fresh_db()
    uvicorn.run(app, port=8001, log_level="warning")
