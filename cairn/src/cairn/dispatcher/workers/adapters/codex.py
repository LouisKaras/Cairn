from __future__ import annotations

from pathlib import Path

from cairn.dispatcher.config import WorkerConfig
from cairn.dispatcher.workers.base import DriverResult, RegexSessionDriver


class CodexDriver(RegexSessionDriver):
    type_name = "codex"
    _SCHEMA_DIR = Path(__file__).with_name("schemas")
    _OUTPUT_SCHEMA = str(_SCHEMA_DIR / "cairn_output.schema.json")
    _BOOTSTRAP_SCHEMA = str(_SCHEMA_DIR / "bootstrap_output.schema.json")
    _BOOTSTRAP_CONCLUDE_SCHEMA = str(_SCHEMA_DIR / "bootstrap_conclude_output.schema.json")

    def _model_args(self, worker: WorkerConfig) -> list[str]:
        return self.model_args(worker)

    def _schema_args(self, phase: str | None) -> list[str]:
        schema = {
            "bootstrap": self._BOOTSTRAP_SCHEMA,
            "bootstrap_conclude": self._BOOTSTRAP_CONCLUDE_SCHEMA,
        }.get(phase, self._OUTPUT_SCHEMA)
        return ["--output-schema", schema]

    def build_healthcheck(self, worker: WorkerConfig) -> list[str]:
        # codex CLI is configured locally; no API keys or base_url needed.
        return [
            "codex",
            "exec",
            *self._model_args(worker),
            "--dangerously-bypass-approvals-and-sandbox",
            "--",
            "Reply with exactly: pong",
        ]

    def build_execute(
        self,
        worker: WorkerConfig,
        prompt: str,
        session: str | None,
        *,
        phase: str | None = None,
    ) -> DriverResult:
        return DriverResult(
            argv=[
                "codex",
                "exec",
                *self._model_args(worker),
                "--dangerously-bypass-approvals-and-sandbox",
                *self._schema_args(phase),
                "--",
                prompt,
            ]
        )

    def build_conclude(
        self,
        worker: WorkerConfig,
        prompt: str,
        session: str,
        *,
        phase: str | None = None,
    ) -> list[str]:
        return [
            "codex",
            "exec",
            "resume",
            *self._model_args(worker),
            "--dangerously-bypass-approvals-and-sandbox",
            *self._schema_args(phase),
            session,
            prompt,
        ]
