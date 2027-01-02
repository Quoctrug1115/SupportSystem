"""Check a message and list the prepared samples."""

from fastapi import APIRouter
from sqlalchemy import select

from .. import schemas as s
from .. import scoring
from ..db import Db
from ..errors import not_found
from ..security import Viewer
from ..tables import SampleMessage

router = APIRouter(tags=["messages"])


@router.post("/analyze")
def analyze(body: s.AnalyzeIn, caller: Viewer, db: Db) -> s.AnalysisOut:
    """Check one message. The text is neither stored nor logged."""
    text = body.text
    if text is None:
        text = (db.get(SampleMessage, body.sample_id) or _missing_sample()).text
    analyzer = scoring.analyzer_for(scoring.current_revision(db))
    return scoring.analysis_out(analyzer, analyzer.analyze(text, body.model))


def _missing_sample():
    raise not_found("Sample")


@router.get("/samples")
def samples(caller: Viewer, db: Db) -> list[s.SampleOut]:
    """Prepared messages with their current result. Made-up ones are for demonstration only."""
    analyzer = scoring.analyzer_for(scoring.current_revision(db))
    found = []
    for sample in db.scalars(select(SampleMessage).order_by(SampleMessage.id)):
        a = analyzer.analyze(sample.text)
        fields = {f: getattr(sample, f) for f in ("id", "title", "text", "source", "scenario", "msg_id", "label", "translation")}
        found.append(s.SampleOut(**fields, language=a.language, level=a.spam.level, score=a.spam.score,
                                 scores=scoring.scores(analyzer, a), warned=a.warnings.active, recommendation=a.recommendation))
    return found
