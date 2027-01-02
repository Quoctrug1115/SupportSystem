"""CSV downloads."""

import csv
import io
from collections.abc import Iterable

from fastapi import Response


def _safe(value) -> str:
    """Excel would run a cell that starts with = + - or @ as a formula, so put an apostrophe in front."""
    text = "" if value is None else str(value)
    return f"'{text}" if text.startswith(("=", "+", "-", "@", "\t", "\r")) else text


def csv_response(filename: str, header: list[str], rows: Iterable[Iterable]) -> Response:
    buffer = io.StringIO()
    writer = csv.writer(buffer)
    writer.writerow(header)
    writer.writerows([v if isinstance(v, (int, float)) else _safe(v) for v in row] for row in rows)
    content = buffer.getvalue().encode("utf-8-sig")  # with this marker Excel shows Vietnamese correctly
    return Response(content, media_type="text/csv", headers={"Content-Disposition": f'attachment; filename="{filename}"'})
