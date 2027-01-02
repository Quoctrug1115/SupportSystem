import pytest

from messagesafe.dataset import load_processed


@pytest.fixture(scope="session")
def messages():
    """The real processed data. Tests that need it are skipped until `make data` has been run."""
    try:
        return load_processed()
    except FileNotFoundError as error:
        pytest.skip(str(error))
