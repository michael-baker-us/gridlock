"""Check that playtest summaries count choices, including truncated logs."""

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class RetrySummaryTest(unittest.TestCase):
    def test_retries_and_advances(self):
        def start(run, level, reason, difficulty=0):
            return dict(type="run_start", run=run, level=level, difficulty=difficulty,
                        start_reason=reason, previous_run=run - 1, continuous_flow=False)

        def end(run, level, reason, difficulty=0):
            return dict(type="run_end", run=run, level=level, difficulty=difficulty,
                        reason=reason, score=120, tick=900, first_swipe_ms=200,
                        accepted=10, rejected=0, failed_lane=0, cleared=12)

        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)
            lines = [
                dict(type="session", layout="global", tuning=16, schema=5),
                start(1, 1, "launch"), end(1, 1, "complete"),
                start(2, 2, "advance"), end(2, 2, "loss"),
                start(3, 2, "retry_loss"), end(3, 2, "complete"),
                start(4, 2, "same_seed"), end(4, 2, "restart"),
                start(5, 2, "difficulty_change", 1), end(5, 2, "quit", 1),
            ]
            (path / "new.jsonl").write_text("\n".join(map(json.dumps, lines)) + '\n{"type":')
            (path / "old.jsonl").write_text("\n".join(map(json.dumps, [
                dict(type="session", layout="global", tuning=16, schema=4),
                start(1, 1, "launch"), end(1, 1, "complete"),
            ])))
            scored = end(1, 1, "complete")
            scored.update(score=230, wait_points=110, nonstop_points=0,
                          cleared_wait_ticks=347, wait_capped=0, remaining_wait_ticks=0)
            (path / "scoring.jsonl").write_text("\n".join(map(json.dumps, [
                dict(type="session", layout="global", tuning=16, schema=6, score_version=2),
                start(1, 1, "launch"), scored,
            ])))
            script = Path(__file__).resolve().parents[1] / "tools/summarize_playtests.py"
            result = subprocess.check_output([sys.executable, script, directory], text=True)
            self.assertIn("scoring v1", result)
            self.assertIn("scoring v2", result)
            self.assertIn("Winning-run median score 230", result)
            self.assertIn("Wait bonus 110", result)
            self.assertIn("Voluntary retries 1/1", result)
            self.assertIn("Voluntary replays 1/2", result)
            self.assertIn("'advance': 1", result)
            self.assertIn("Legacy sessions: retry intent unknown", result)
            self.assertIn("'difficulty_change': 1", result)


if __name__ == "__main__":
    unittest.main()
