"""Fix 31: outcomes produced while the job is being stopped must not be recorded."""
import json

import evaluation.run_matrix as RM


def _fake_run(bench, task, cond, model, seed, budget):
    return {"bench": bench, "task": task, "condition": cond, "model": model, "seed": seed,
            "status": "budget", "success": False, "test_pass_rate": 0.0, "seconds": 1, "total": {"out_tokens": 1}}


def _run(monkeypatch, tmp_path, alive, stopping=False):
    out = tmp_path / "raw.jsonl"
    monkeypatch.setattr(RM, "run_one", _fake_run)
    monkeypatch.setattr(RM, "select_tasks", lambda bench, spec: ["T1", "T2"])
    monkeypatch.setattr(RM, "raw_path", lambda *a: out)
    monkeypatch.setattr(RM, "ollama_alive", lambda: alive)
    monkeypatch.setattr(RM, "_STOPPING", stopping)
    RM.main(["--bench", "classeval", "--model", "m", "--conditions", "single", "--seeds", "1", "--workers", "1"])
    return [json.loads(l) for l in out.read_text().splitlines()] if out.exists() else []


def test_rows_written_while_ollama_alive(monkeypatch, tmp_path):
    assert {r["task"] for r in _run(monkeypatch, tmp_path, alive=True)} == {"T1", "T2"}


def test_rows_dropped_when_ollama_gone(monkeypatch, tmp_path):
    assert _run(monkeypatch, tmp_path, alive=False) == []


def test_rows_dropped_after_stop_signal(monkeypatch, tmp_path):
    assert _run(monkeypatch, tmp_path, alive=True, stopping=True) == []
