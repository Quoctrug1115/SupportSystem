"""A database that was made with an older version of the project keeps working after an update."""

from types import SimpleNamespace

from sqlalchemy import select, text
from sqlalchemy.orm import Session

from messagesafe.api import schemas, scoring, simulate
from messagesafe.api.db import get_engine
from messagesafe.api.routers.cases import save
from messagesafe.api.seed import seed
from messagesafe.api.tables import Case, RulesetRevision, Run, RunItem, User
from messagesafe.rules import RULES_VERSION

ASKS_FOR_A_CODE = "Reply with the verification code we just sent you"


def test_new_rules_arrive_and_old_results_stay(database):
    with get_engine().connect() as connection:
        everything = connection.begin()  # taken back at the end, so the other tests do not notice
        db = Session(connection, join_transaction_mode="create_savepoint")

        # A database as it was when rules v1 were the newest.
        db.execute(text("DELETE FROM runs"))
        db.execute(text("DELETE FROM ruleset_revisions"))
        db.add(RulesetRevision(version="v1", settings={}))
        db.flush()
        old_run = simulate.create_run(db, schemas.RunSettings(), owner=None)
        user = SimpleNamespace(user=db.scalar(select(User).where(User.username == "viewer")))
        old_case = save(schemas.CaseIn(text=ASKS_FOR_A_CODE), user, db)
        assert old_case.analysis.versions.ruleset_version == old_run.ruleset_version == "v1"

        seed(db)
        seed(db)  # starting the system again adds nothing

        assert db.scalars(select(RulesetRevision.version).order_by(RulesetRevision.id)).all() == ["v1", RULES_VERSION]
        assert db.scalars(select(Run.ruleset_version).where(Run.owner_id.is_(None)).order_by(Run.id)).all() == ["v1", RULES_VERSION]
        new_case = save(schemas.CaseIn(text=ASKS_FOR_A_CODE), user, db)
        assert new_case.analysis.versions.ruleset_version == RULES_VERSION

        # The old case still shows the words of the old rules, and the old run can still be explained.
        again = scoring.case_analysis(db.get(Case, old_case.id))
        assert again == old_case.analysis
        assert again.warnings.signs[0].title != new_case.analysis.warnings.signs[0].title
        rules = scoring.analyzer_for(scoring.revision(db, "v1"))
        for item, message in db.execute(simulate.items_query(old_run).where(RunItem.warned)):
            assert rules.analyze(message.text).warnings.points == item.points

        db.close()
        everything.rollback()
