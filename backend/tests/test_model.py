import json
import math

import numpy as np
import pytest

from messagesafe import train
from messagesafe.model import LinearTextModel
from messagesafe.paths import ARTIFACTS_DIR
from messagesafe.textnorm import clean, normalize


@pytest.fixture(scope="module", params=list(train.FAMILIES))
def fitted(request, messages):
    sample = messages[messages["split"] == "train"].iloc[:900]
    texts, y = sample["text"].to_numpy(dtype=object), (sample["label"] == "spam").to_numpy().astype(int)
    params = train.FAMILIES[request.param][3][0]
    original = train.fit_calibrated(request.param, params, texts, y, sample["cluster_id"].to_numpy())
    return original, train.export(request.param, original)


def test_exported_table_matches_scikit_learn(fitted, messages):
    original, exported = fitted
    texts = messages["text"].iloc[-400:].tolist() + ["", "zzzz qqqq"]
    expected = original.predict_proba(np.array(texts, dtype=object))[:, 1]
    assert np.allclose([exported.score(t).probability for t in texts], expected, atol=1e-6)


def test_explanation_adds_up_to_the_score(fitted):
    _, model = fitted
    score = model.score("URGENT! You won a £1000 prize, call 09061749602 now to claim")
    log_odds = score.bias + sum(c.weight for c in score.contributions)
    assert math.isclose(1 / (1 + math.exp(-log_odds)), score.probability, rel_tol=1e-9)


def test_explanation_points_at_the_phrase(fitted):
    _, model = fitted
    text = clean("Free entry! txt WIN to 87121, free ringtone www.win.co.uk")
    for c in model.score(text).contributions:
        for start, end in c.spans:
            assert normalize(text[start:end]) == c.phrase


def test_save_and_load(fitted, tmp_path):
    _, model = fitted
    model.save(tmp_path / "m.json")
    assert LinearTextModel.load(tmp_path / "m.json") == model


def _close(a, b, path=""):
    if isinstance(a, dict):
        assert a.keys() == b.keys(), path
        for k in a:
            _close(a[k], b[k], f"{path}/{k}")
    elif isinstance(a, list):
        assert len(a) == len(b), path
        for i, (x, y) in enumerate(zip(a, b)):
            _close(x, y, f"{path}[{i}]")
    elif isinstance(a, float):
        assert math.isclose(a, b, abs_tol=1e-4), f"{path}: {a} != {b}"
    else:
        assert a == b, path


def test_training_again_gives_the_same_numbers(messages, tmp_path):
    saved = ARTIFACTS_DIR / train.MODEL_VERSION / "metrics.json"
    if not saved.exists():
        pytest.skip("No trained model yet. Run `make train` first.")
    again, _ = train.run(tmp_path)
    _close(json.loads(saved.read_text(encoding="utf-8")), json.loads(json.dumps(again)))
