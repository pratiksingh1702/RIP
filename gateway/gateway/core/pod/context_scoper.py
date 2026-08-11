"""Context Scoper for RIP Pods — builds N-hop graph expansions from pinned seed files and graph entities."""

from __future__ import annotations

import logging
import os
from pathlib import Path
from typing import Any
from uuid import UUID as UUIDType

from sqlalchemy import select, text

from gateway.core.agent.impact_checker import ImpactChecker
from gateway.storage.database import async_session_factory
from gateway.storage.models import PodContextScopeModel

logger = logging.getLogger(__name__)


class PodContextScoper:
    """Manages context scoping and N-hop graph expansion for a Feature Pod."""

    def __init__(self):
        self.impact_checker = ImpactChecker()

    async def get_scope(self, pod_id: str | UUIDType) -> dict[str, Any]:
        """Fetch raw scope definition for a pod."""
        pod_id_str = str(pod_id)
        async with async_session_factory() as session:
            stmt = select(PodContextScopeModel).where(PodContextScopeModel.pod_id == pod_id_str)
            result = await session.execute(stmt)
            scope_model = result.scalar_one_or_none()

            if not scope_model:
                return {
                    "pod_id": pod_id_str,
                    "pinned_files": [],
                    "pinned_entities": [],
                    "auto_expand_hops": 2,
                    "refresh_policy": "live",
                }

            return {
                "pod_id": pod_id_str,
                "pinned_files": scope_model.pinned_files or [],
                "pinned_entities": scope_model.pinned_entities or [],
                "auto_expand_hops": scope_model.auto_expand_hops or 2,
                "refresh_policy": scope_model.refresh_policy or "live",
            }

    async def expand_scope(self, pod_id: str | UUIDType, project_root: str | None = None) -> list[str]:
        """Expand pinned files and entities N hops through RIP AST and git dependency graphs."""
        scope = await self.get_scope(pod_id)
        seed_files = scope.get("pinned_files", [])
        hops = scope.get("auto_expand_hops", 2)

        if not seed_files:
            return []

        expanded_files: set[str] = set(seed_files)
        current_layer: set[str] = set(seed_files)

        root_dir = project_root or os.getcwd()

        for hop in range(hops):
            next_layer: set[str] = set()
            for file_path in current_layer:
                full_path = os.path.join(root_dir, file_path) if not os.path.isabs(file_path) else file_path
                if os.path.exists(full_path):
                    # Check impact checker for downstream callers/imports
                    try:
                        impact = await self.impact_checker.check_impact(file_path, project_root=root_dir)
                        affected = impact.get("affected_files", [])
                        for aff in affected:
                            if aff not in expanded_files:
                                next_layer.add(aff)
                    except Exception as e:
                        logger.debug("CONTEXT_SCOPER: Hop %d impact check error on %s: %s", hop, file_path, e)

            expanded_files.update(next_layer)
            current_layer = next_layer
            if not current_layer:
                break

        return sorted(list(expanded_files))

    async def update_scope(
        self,
        pod_id: str | UUIDType,
        pinned_files: list[str] | None = None,
        pinned_entities: list[str] | None = None,
        auto_expand_hops: int | None = None,
        refresh_policy: str | None = None,
    ) -> bool:
        """Update pod context scope configuration."""
        pod_id_str = str(pod_id)
        async with async_session_factory() as session:
            stmt = select(PodContextScopeModel).where(PodContextScopeModel.pod_id == pod_id_str)
            result = await session.execute(stmt)
            scope = result.scalar_one_or_none()

            if not scope:
                scope = PodContextScopeModel(pod_id=pod_id_str)
                session.add(scope)

            if pinned_files is not None:
                scope.pinned_files = pinned_files
            if pinned_entities is not None:
                scope.pinned_entities = pinned_entities
            if auto_expand_hops is not None:
                scope.auto_expand_hops = auto_expand_hops
            if refresh_policy is not None:
                scope.refresh_policy = refresh_policy

            await session.commit()
            return True


_scoper_instance: PodContextScoper | None = None


def get_pod_context_scoper() -> PodContextScoper:
    global _scoper_instance
    if _scoper_instance is None:
        _scoper_instance = PodContextScoper()
    return _scoper_instance
