"""General utilities for Gateway server."""

from __future__ import annotations
from uuid import UUID

def parse_uuid(val: str | UUID | None) -> UUID | str | None:
    if val is None:
        return None
    if isinstance(val, UUID):
        return val
    try:
        return UUID(str(val))
    except (ValueError, TypeError):
        return str(val)
