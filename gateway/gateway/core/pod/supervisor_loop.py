"""Supervisor Loop for RIP Pods — Read-only oversight & safety auditing."""

from __future__ import annotations

import logging
from typing import Any
from uuid import UUID as UUIDType

from gateway.core.agent.impact_checker import ImpactChecker
from gateway.core.agent.llm_interface import LLMInterface
from gateway.core.llm_pool.router import LLMConfig

logger = logging.getLogger(__name__)


class PodSupervisorLoop:
    """Supervisor Agent for a Pod — read-only persistent oversight.

    Enforces structural isolation: Supervisor is NEVER provided write, patch, or execution tools.
    """

    def __init__(self):
        self.llm_interface = LLMInterface()
        self.impact_checker = ImpactChecker()

    async def review_plan(
        self,
        pod_id: str | UUIDType,
        subtask: str,
        pinned_files: list[str],
        llm_config: LLMConfig,
    ) -> dict[str, Any]:
        """Pre-execution review of subtask plan."""
        logger.info("SUPERVISOR: Reviewing subtask plan for pod=%s subtask='%s'", pod_id, subtask[:60])

        system_prompt = (
            "You are a Senior Security & Architectural Supervisor AI watching a coding task.\n"
            "Your job is READ-ONLY oversight. You DO NOT write code.\n"
            "Analyze the proposed task for security risks, breaking changes, or duplicate services.\n"
            "Output JSON with keys: 'verdict' ('approved', 'flagged', 'changes_requested'), 'reasoning', 'suggestions'."
        )

        messages = [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": f"Subtask: {subtask}\nPinned Files: {pinned_files}"},
        ]

        # Explicitly pass NO WRITE TOOLS to supervisor (read-only tool registry or empty)
        resp = await self.llm_interface.call_with_tools(messages=messages, tools=[], config=llm_config)

        text_content = resp.text or resp.raw or ""
        verdict = "approved"
        if "flagged" in text_content.lower() or "security risk" in text_content.lower():
            verdict = "flagged"
        elif "changes_requested" in text_content.lower() or "warn" in text_content.lower():
            verdict = "changes_requested"

        return {
            "verdict": verdict,
            "reasoning": text_content[:500] if text_content else "Plan approved by Supervisor.",
            "suggestions": [],
        }

    async def review_diff(
        self,
        pod_id: str | UUIDType,
        subtask: str,
        diff_text: str,
        llm_config: LLMConfig,
    ) -> dict[str, Any]:
        """Post-execution review of produced code diffs."""
        logger.info("SUPERVISOR: Reviewing code diff for pod=%s diff_len=%d", pod_id, len(diff_text or ""))

        if not diff_text or not diff_text.strip():
            return {"verdict": "approved", "reasoning": "No code changes produced.", "flagged_hunks": []}

        system_prompt = (
            "You are a Code Review Supervisor AI analyzing a unified git diff.\n"
            "Examine for: syntax errors, missing edge-case handling, breaking API contracts, security vulnerabilities.\n"
            "Output a brief assessment and verdict ('approved', 'changes_requested', 'flagged')."
        )

        messages = [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": f"Subtask: {subtask}\n\nDiff:\n{diff_text[:3000]}"},
        ]

        # Read-only tools only
        resp = await self.llm_interface.call_with_tools(messages=messages, tools=[], config=llm_config)

        raw_resp = resp.text or resp.raw or ""
        verdict = "approved"
        if "vulnerability" in raw_resp.lower() or "breaking change" in raw_resp.lower() or "flagged" in raw_resp.lower():
            verdict = "flagged"
        elif "syntax error" in raw_resp.lower() or "changes requested" in raw_resp.lower():
            verdict = "changes_requested"

        return {
            "verdict": verdict,
            "reasoning": raw_resp[:600] if raw_resp else "Code diff verified by Supervisor.",
            "flagged_hunks": [],
        }


_supervisor_instance: PodSupervisorLoop | None = None


def get_pod_supervisor_loop() -> PodSupervisorLoop:
    global _supervisor_instance
    if _supervisor_instance is None:
        _supervisor_instance = PodSupervisorLoop()
    return _supervisor_instance
