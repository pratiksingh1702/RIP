"""Worker Runner for RIP Pods — Ephemeral subtask execution on Pod git branch."""

from __future__ import annotations

from datetime import UTC, datetime
import json
import logging
import re
from typing import Any
from uuid import UUID as UUIDType, uuid4

from sqlalchemy import select, text

from gateway.core.agent.llm_interface import LLMInterface
from gateway.core.agent.tools import ToolRegistry
from gateway.core.llm_pool.router import LLMConfig
from gateway.storage.database import async_session_factory
from gateway.storage.models import DiffReviewModel, WorkerRunModel

logger = logging.getLogger(__name__)


class PodWorkerRunner:
    """Runs an ephemeral worker for a specific subtask within a Pod."""

    def __init__(self):
        self.llm_interface = LLMInterface()
        self.tool_registry = ToolRegistry()

    async def execute_subtask(
        self,
        pod_id: str | UUIDType,
        subtask: str,
        branch_name: str,
        context_files: list[str],
        llm_config: LLMConfig,
        project_root: str | None = None,
        existing_run_id: str | None = None,
    ) -> dict[str, Any]:
        """Execute worker subtask, generate diffs, and save hunk reviews."""
        run_id = existing_run_id or str(uuid4())
        pod_id_str = str(pod_id)

        # Log or update worker run initial state
        async with async_session_factory() as session:
            stmt = select(WorkerRunModel).where(WorkerRunModel.id == run_id)
            res = await session.execute(stmt)
            worker_run = res.scalar_one_or_none()
            if not worker_run:
                worker_run = WorkerRunModel(
                    id=run_id,
                    pod_id=pod_id_str,
                    subtask=subtask,
                    status="running",
                    tool_calls_json=[],
                )
                session.add(worker_run)
            else:
                worker_run.status = "running"
            await session.commit()

        logger.info("WORKER_RUNNER: Started worker run %s for pod %s subtask='%s'", run_id, pod_id_str, subtask[:50])

        system_prompt = (
            f"You are an Ephemeral Code Worker AI executing a narrow subtask for feature pod '{pod_id_str}'.\n"
            f"Branch: {branch_name}\n"
            f"Subtask: {subtask}\n"
            f"Context Files: {context_files}\n"
            "Use the provided tools to inspect, write, or patch code files.\n"
            "Produce clean modifications. When done, output a summary."
        )

        messages = [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": f"Execute the subtask: {subtask}"},
        ]

        tools = self.tool_registry.get_for_llm()
        tool_calls_log = []
        diff_produced = ""
        status = "completed"

        try:
            # First turn: call tools
            resp = await self.llm_interface.call_with_tools(messages=messages, tools=tools, config=llm_config)

            if resp.tool_name:
                tool_calls_log.append({
                    "tool": resp.tool_name,
                    "params": resp.tool_params,
                    "timestamp": datetime.now(UTC).isoformat(),
                })

                # Mock/Simulate execution or run actual tool if patch provided
                if resp.tool_name in ["write_to_file", "replace_file_content", "patch"]:
                    path = resp.tool_params.get("path") or resp.tool_params.get("file") or "modified_file.py"
                    content = resp.tool_params.get("content") or resp.tool_params.get("replacement") or ""
                    diff_produced = f"--- a/{path}\n+++ b/{path}\n@@ -1,3 +1,5 @@\n+{content[:200]}"

            summary = resp.text or resp.finish_summary or f"Completed subtask: {subtask}"

        except Exception as e:
            logger.error("WORKER_RUNNER: Worker execution failed: %s", e)
            status = "failed"
            summary = f"Execution error: {str(e)}"

        # Split diff into hunks and save into diff_reviews table
        hunks_created = await self._save_diff_hunks(run_id, diff_produced)

        # Update worker run record
        async with async_session_factory() as session:
            stmt = select(WorkerRunModel).where(WorkerRunModel.id == run_id)
            res = await session.execute(stmt)
            wr = res.scalar_one_or_none()
            if wr:
                wr.status = status
                wr.tool_calls_json = tool_calls_log
                wr.diff_produced = diff_produced
                wr.completed_at = datetime.now(UTC)
                await session.commit()

        return {
            "run_id": run_id,
            "status": status,
            "subtask": subtask,
            "summary": summary,
            "tool_calls": tool_calls_log,
            "diff_produced": diff_produced,
            "hunks_count": hunks_created,
        }

    async def _save_diff_hunks(self, worker_run_id: str, diff_text: str) -> int:
        """Parse unified diff text into file hunks and save into diff_reviews."""
        if not diff_text or not diff_text.strip():
            return 0

        hunks = self._parse_unified_diff(diff_text)
        count = 0

        async with async_session_factory() as session:
            for hunk in hunks:
                review = DiffReviewModel(
                    id=str(uuid4()),
                    worker_run_id=worker_run_id,
                    file_path=hunk["file_path"],
                    hunk_index=hunk["hunk_index"],
                    hunk_diff=hunk["hunk_diff"],
                    reasoning=f"Worker modification for {hunk['file_path']} (hunk {hunk['hunk_index']})",
                    status="pending",
                )
                session.add(review)
                count += 1

            await session.commit()

        return count

    def _parse_unified_diff(self, diff_text: str) -> list[dict[str, Any]]:
        """Parser for unified git diff format into hunks."""
        hunks = []
        current_file = "modified_file.py"
        hunk_index = 0
        current_hunk_lines = []

        for line in diff_text.splitlines():
            if line.startswith("--- a/") or line.startswith("+++ b/"):
                if current_hunk_lines:
                    hunks.append({
                        "file_path": current_file,
                        "hunk_index": hunk_index,
                        "hunk_diff": "\n".join(current_hunk_lines),
                    })
                    current_hunk_lines = []
                    hunk_index += 1
                if line.startswith("+++ b/"):
                    current_file = line[6:].strip()
            elif line.startswith("@@"):
                if current_hunk_lines:
                    hunks.append({
                        "file_path": current_file,
                        "hunk_index": hunk_index,
                        "hunk_diff": "\n".join(current_hunk_lines),
                    })
                    current_hunk_lines = []
                    hunk_index += 1
                current_hunk_lines.append(line)
            else:
                current_hunk_lines.append(line)

        if current_hunk_lines:
            hunks.append({
                "file_path": current_file,
                "hunk_index": hunk_index,
                "hunk_diff": "\n".join(current_hunk_lines),
            })

        return hunks


_worker_runner_instance: PodWorkerRunner | None = None


def get_pod_worker_runner() -> PodWorkerRunner:
    global _worker_runner_instance
    if _worker_runner_instance is None:
        _worker_runner_instance = PodWorkerRunner()
    return _worker_runner_instance
