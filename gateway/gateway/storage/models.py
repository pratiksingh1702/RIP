"""ORM models for Context Gateway."""

from __future__ import annotations

from datetime import UTC, datetime
from typing import Any
from uuid import UUID as UUIDType
from uuid import uuid4

from sqlalchemy import (
    JSON,
    Boolean,
    CheckConstraint,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
    TypeDecorator,
    UniqueConstraint,
)
from sqlalchemy.dialects.postgresql import UUID as PostgresUUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from gateway.storage.database import Base


# Portable UUID type that works with both SQLite and PostgreSQL
class PortableUUID(TypeDecorator):
    impl = String
    cache_ok = True

    def load_dialect_impl(self, dialect):
        if dialect.name == 'postgresql':
            return dialect.type_descriptor(PostgresUUID(as_uuid=True))
        return dialect.type_descriptor(String(36))

    def process_bind_param(self, value, dialect):
        if value is None:
            return value
        if isinstance(value, UUIDType):
            return str(value)
        return value

    def process_result_value(self, value, dialect):
        if value is None:
            return value
        if isinstance(value, UUIDType):
            return value
        try:
            return UUIDType(str(value))
        except (AttributeError, TypeError, ValueError):
            return value


# Portable ARRAY type that uses JSON for SQLite, native ARRAY for PostgreSQL
class PortableArray(TypeDecorator):
    impl = JSON
    cache_ok = True

    def __init__(self, item_type: Any, dimensions: int = 1):
        super().__init__()
        self.item_type = item_type
        self.dimensions = dimensions

    def load_dialect_impl(self, dialect):
        if dialect.name == 'postgresql':
            from sqlalchemy import ARRAY
            return dialect.type_descriptor(ARRAY(self.item_type, dimensions=self.dimensions))
        return dialect.type_descriptor(JSON)

    def process_bind_param(self, value, dialect):
        if dialect.name == 'postgresql':
            return value
        if value is None:
            return []
        return list(value)

    def process_result_value(self, value, dialect):
        if dialect.name == 'postgresql':
            return value
        if value is None:
            return []
        return list(value)


class Session(Base):
    """Session tracking."""

    __tablename__ = "sessions"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    agent_type: Mapped[str] = mapped_column(String(50), nullable=False)
    task_description: Mapped[str] = mapped_column(Text, nullable=False)
    intent: Mapped[str] = mapped_column(String(50), nullable=False)
    domain: Mapped[str | None] = mapped_column(String(100))
    risk_level: Mapped[str | None] = mapped_column(String(20))
    files_accessed: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    nodes_accessed: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    sources_used: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    tokens_retrieved: Mapped[int] = mapped_column(Integer, default=0)
    tokens_delivered: Mapped[int] = mapped_column(Integer, default=0)
    tokens_saved: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(20), default="in_progress")
    outcome: Mapped[str | None] = mapped_column(Text)
    files_modified: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    ended_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    git_branch: Mapped[str | None] = mapped_column(String(255))
    project_id: Mapped[UUIDType | None] = mapped_column(PortableUUID)
    user_id: Mapped[str | None] = mapped_column(String(255))

    events: Mapped[list[SessionEvent]] = relationship("SessionEvent", back_populates="session", cascade="all, delete-orphan")
    feedback: Mapped[Feedback | None] = relationship("Feedback", back_populates="session", cascade="all, delete-orphan", uselist=False)


class SessionEvent(Base):
    """Session event analytics."""

    __tablename__ = "session_events"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    session_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("sessions.id", ondelete="CASCADE"), nullable=False)
    event_type: Mapped[str] = mapped_column(String(50), nullable=False)
    data: Mapped[dict | None] = mapped_column(JSON)
    duration_ms: Mapped[int | None] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))

    session: Mapped[Session] = relationship("Session", back_populates="events")


class Feedback(Base):
    """Feedback for learning loop."""

    __tablename__ = "feedback"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    session_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("sessions.id", ondelete="CASCADE"), nullable=False, unique=True)
    rating: Mapped[int | None] = mapped_column(Integer, CheckConstraint("rating BETWEEN 1 AND 5"))
    was_helpful: Mapped[bool | None] = mapped_column(Boolean)
    missing_context: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    irrelevant_context: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    comment: Mapped[str | None] = mapped_column(Text)
    prompt_id: Mapped[UUIDType | None] = mapped_column(PortableUUID)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))

    session: Mapped[Session] = relationship("Session", back_populates="feedback")


class SourceHealth(Base):
    """Source health tracking."""

    __tablename__ = "source_health"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    source_name: Mapped[str] = mapped_column(String(100), nullable=False)
    is_available: Mapped[bool] = mapped_column(Boolean, default=True)
    avg_latency_ms: Mapped[int | None] = mapped_column(Integer)
    error_rate: Mapped[float] = mapped_column(Float, default=0.0)
    last_checked_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class RegisteredSource(Base):
    """Runtime-configurable Gateway source registry."""

    __tablename__ = "registered_sources"
    __table_args__ = (UniqueConstraint("project_id", "name", name="uq_registered_source_project_name"),)

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    name: Mapped[str] = mapped_column(String(100), nullable=False)
    project_id: Mapped[str | None] = mapped_column(String(255))
    kind: Mapped[str] = mapped_column(String(20), nullable=False, default="mcp")
    transport: Mapped[str] = mapped_column(String(20), nullable=False, default="http")
    endpoint_url: Mapped[str | None] = mapped_column(Text)
    auth_type: Mapped[str] = mapped_column(String(50), nullable=False, default="none")
    credential_ref: Mapped[str | None] = mapped_column(String(120))
    mcp_config: Mapped[dict] = mapped_column(JSON, default=dict)
    domain_hints: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    priority_hint: Mapped[int] = mapped_column(Integer, default=50)
    enabled: Mapped[bool] = mapped_column(Boolean, default=True)
    health_status: Mapped[str] = mapped_column(String(30), default="unknown")
    protected: Mapped[bool] = mapped_column(Boolean, default=False)
    usable_as: Mapped[list[str]] = mapped_column(PortableArray(Text), default=lambda: ["retrieval"])
    block_display: Mapped[dict | None] = mapped_column(JSON)
    created_by: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class EventStore(Base):
    """Postgres-backed event store."""

    __tablename__ = "events"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    org_id: Mapped[str | None] = mapped_column(String(255))
    project_id: Mapped[str | None] = mapped_column(String(255))
    session_id: Mapped[str | None] = mapped_column(String(255))
    workflow_run_id: Mapped[str | None] = mapped_column(String(255))
    event_type: Mapped[str] = mapped_column(String(100), nullable=False)
    source_block_id: Mapped[str | None] = mapped_column(String(100))
    payload: Mapped[dict] = mapped_column(JSON, default=dict)
    ts: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class WorkflowDraft(Base):
    """Workflow draft for building workflows."""

    __tablename__ = "workflow_drafts"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    owner_user_id: Mapped[str] = mapped_column(String(255), nullable=False)
    scope: Mapped[str] = mapped_column(String(50), nullable=False, default="project")
    project_id: Mapped[str | None] = mapped_column(String(255))
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    description: Mapped[str | None] = mapped_column(Text)
    category: Mapped[str | None] = mapped_column(String(50))
    version: Mapped[str] = mapped_column(String(20), default="1.0.0")
    source: Mapped[str] = mapped_column(String(20), default="draft")
    source_template_id: Mapped[str | None] = mapped_column(String(255))
    canvas_state: Mapped[dict] = mapped_column(JSON, default=dict)
    visibility: Mapped[str] = mapped_column(String(20), default="private")
    status: Mapped[str] = mapped_column(String(50), nullable=False, default="draft")
    blocks: Mapped[list[dict]] = mapped_column(JSON, default=list)
    run_count: Mapped[int] = mapped_column(Integer, default=0)
    last_run_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    avg_duration_ms: Mapped[int | None] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class WorkflowWire(Base):
    """Canvas wire connecting one workflow block output to another input."""

    __tablename__ = "workflow_wires"
    __table_args__ = (
        UniqueConstraint(
            "workflow_id",
            "source_step_id",
            "source_port",
            "target_step_id",
            "target_port",
            name="uq_workflow_wire_ports",
        ),
    )

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    workflow_id: Mapped[UUIDType] = mapped_column(
        PortableUUID,
        ForeignKey("workflow_drafts.id", ondelete="CASCADE"),
        nullable=False,
    )
    source_step_id: Mapped[str] = mapped_column(String(100), nullable=False)
    source_port: Mapped[str] = mapped_column(String(50), nullable=False, default="output")
    target_step_id: Mapped[str] = mapped_column(String(100), nullable=False)
    target_port: Mapped[str] = mapped_column(String(50), nullable=False)
    mapping: Mapped[dict] = mapped_column(JSON, default=lambda: {"type": "direct"})
    wire_color: Mapped[str] = mapped_column(String(7), default="#3B82F6")
    label: Mapped[str | None] = mapped_column(String(100))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class WorkflowRun(Base):
    """Running or completed workflow."""

    __tablename__ = "workflow_runs"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    draft_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("workflow_drafts.id", ondelete="CASCADE"), nullable=False)
    status: Mapped[str] = mapped_column(String(50), nullable=False, default="pending")
    state: Mapped[dict] = mapped_column(JSON, default=dict)
    started_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class WorkflowPolicy(Base):
    """Single-user workflow policy guard for write actions."""

    __tablename__ = "workflow_policies"
    __table_args__ = (UniqueConstraint("action", name="uq_workflow_policy_action"),)

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    action: Mapped[str] = mapped_column(String(120), nullable=False)
    requires_approval: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    allowed_repos: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class PromptTemplate(Base):
    """Prompt template for LLM calls."""

    __tablename__ = "prompt_templates"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    version: Mapped[str] = mapped_column(String(50), nullable=False, default="1.0.0")
    system_prompt: Mapped[str] = mapped_column(Text, nullable=True)
    prompt_template: Mapped[str] = mapped_column(Text, nullable=False)
    variables: Mapped[list[str]] = mapped_column(JSON, default=list)
    owner_org: Mapped[str | None] = mapped_column(String(255))
    visibility: Mapped[str] = mapped_column(String(50), nullable=False, default="private")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class SourceCredential(Base):
    """Encrypted credential material referenced by registered sources."""

    __tablename__ = "source_credentials"

    ref: Mapped[str] = mapped_column(String(120), primary_key=True)
    source_id: Mapped[UUIDType | None] = mapped_column(PortableUUID)
    encrypted_value: Mapped[str] = mapped_column(Text, nullable=False)
    masked_value: Mapped[str] = mapped_column(String(40), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class OAuthProvider(Base):
    """Server-operator configured OAuth provider registration."""

    __tablename__ = "oauth_providers"

    id: Mapped[str] = mapped_column(String(80), primary_key=True)
    display_name: Mapped[str] = mapped_column(String(120), nullable=False)
    authorize_url: Mapped[str] = mapped_column(Text, nullable=False)
    token_url: Mapped[str] = mapped_column(Text, nullable=False)
    revoke_url: Mapped[str | None] = mapped_column(Text)
    client_id: Mapped[str] = mapped_column(Text, nullable=False)
    client_secret: Mapped[str] = mapped_column(Text, nullable=False)
    default_scopes: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    supports_pkce: Mapped[bool] = mapped_column(Boolean, default=True)
    icon_key: Mapped[str] = mapped_column(String(80), nullable=False)
    allowed_redirect_uris: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    enabled: Mapped[bool] = mapped_column(Boolean, default=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class PendingOAuthRequest(Base):
    """Short-lived OAuth authorization request state."""

    __tablename__ = "pending_oauth_requests"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    source_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("registered_sources.id", ondelete="CASCADE"), nullable=False)
    provider_id: Mapped[str] = mapped_column(String(80), ForeignKey("oauth_providers.id"), nullable=False)
    state: Mapped[str] = mapped_column(String(160), nullable=False, unique=True)
    code_verifier: Mapped[str | None] = mapped_column(Text)
    redirect_uri: Mapped[str] = mapped_column(Text, nullable=False)
    client_type: Mapped[str] = mapped_column(String(20), nullable=False)
    requested_by: Mapped[str | None] = mapped_column(String(255))
    user_id: Mapped[str | None] = mapped_column(String(255))
    project_id: Mapped[str | None] = mapped_column(String(255))
    status: Mapped[str] = mapped_column(String(20), default="pending")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)


class OAuthToken(Base):
    """Encrypted tokens for an OAuth-connected source."""

    __tablename__ = "oauth_tokens"
    __table_args__ = (UniqueConstraint("provider_id", "account_label", name="uq_oauth_provider_account_label"),)

    source_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("registered_sources.id", ondelete="CASCADE"), primary_key=True)
    provider_id: Mapped[str] = mapped_column(String(80), ForeignKey("oauth_providers.id"), nullable=False)
    access_token: Mapped[str] = mapped_column(Text, nullable=False)
    refresh_token: Mapped[str | None] = mapped_column(Text)
    scope: Mapped[str | None] = mapped_column(Text)
    token_type: Mapped[str] = mapped_column(String(40), default="Bearer")
    account_label: Mapped[str] = mapped_column(String(255), nullable=False)
    expires_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    last_refreshed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    status: Mapped[str] = mapped_column(String(30), default="active")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class UserOAuthToken(Base):
    """Encrypted OAuth tokens scoped to one RIP API-key user and project."""

    __tablename__ = "user_oauth_tokens"
    __table_args__ = (
        UniqueConstraint("source_id", "user_id", "project_id", name="uq_user_oauth_source_user_project"),
    )

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    source_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("registered_sources.id", ondelete="CASCADE"), nullable=False)
    provider_id: Mapped[str] = mapped_column(String(80), ForeignKey("oauth_providers.id"), nullable=False)
    user_id: Mapped[str] = mapped_column(String(255), nullable=False)
    project_id: Mapped[str] = mapped_column(String(255), nullable=False, default="")
    access_token: Mapped[str] = mapped_column(Text, nullable=False)
    refresh_token: Mapped[str | None] = mapped_column(Text)
    scope: Mapped[str | None] = mapped_column(Text)
    token_type: Mapped[str] = mapped_column(String(40), default="Bearer")
    account_label: Mapped[str] = mapped_column(String(255), nullable=False)
    expires_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    last_refreshed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    status: Mapped[str] = mapped_column(String(30), default="active")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )


class SourceProjectLink(Base):
    """Project allocations for one user's connected source credential."""

    __tablename__ = "source_project_links"
    __table_args__ = (
        UniqueConstraint("user_oauth_token_id", "project_id", name="uq_source_project_link_token_project"),
    )

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    user_oauth_token_id: Mapped[UUIDType] = mapped_column(
        PortableUUID,
        ForeignKey("user_oauth_tokens.id", ondelete="CASCADE"),
        nullable=False,
    )
    project_id: Mapped[str] = mapped_column(String(255), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class GatewaySetting(Base):
    """Editable Gateway defaults exposed to mobile Settings."""

    __tablename__ = "gateway_settings"

    key: Mapped[str] = mapped_column(String(100), primary_key=True)
    value: Mapped[dict] = mapped_column(JSON, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )



# ---- Sandbox Models ----


class AuditLog(Base):
    """Access decision audit logs."""
    __tablename__ = "audit_logs"
    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    timestamp: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    session_id: Mapped[str] = mapped_column(String(100), nullable=False)
    user_id: Mapped[str | None] = mapped_column(String(255))
    role: Mapped[str] = mapped_column(String(50), nullable=False)
    action: Mapped[str] = mapped_column(String(100), nullable=False)
    source: Mapped[str | None] = mapped_column(String(100))
    allowed: Mapped[bool] = mapped_column(Boolean, nullable=False)
    reason: Mapped[str | None] = mapped_column(Text)

class SandboxSessionModel(Base):
    """Active sandbox session tracking."""
    __tablename__ = "sandbox_sessions"
    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    sandbox_id: Mapped[str] = mapped_column(String(100), nullable=False, index=True)
    project_id: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    user_id: Mapped[str] = mapped_column(String(255), nullable=False)
    environment: Mapped[str] = mapped_column(String(50), nullable=False)
    status: Mapped[str] = mapped_column(String(20), default="running")
    commands_count: Mapped[int] = mapped_column(Integer, default=0)
    is_shared: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    ended_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

class SandboxSnapshot(Base):
    """Saved sandbox state."""
    __tablename__ = "sandbox_snapshots"
    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    sandbox_id: Mapped[str] = mapped_column(String(100), nullable=False, index=True)
    snapshot_tag: Mapped[str] = mapped_column(String(100), nullable=False)
    label: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))

class SandboxCommandLog(Base):
    """Audit log for sandbox commands."""
    __tablename__ = "sandbox_command_log"
    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    sandbox_id: Mapped[str] = mapped_column(String(100), nullable=False, index=True)
    user_id: Mapped[str] = mapped_column(String(255), nullable=False)
    project_id: Mapped[str] = mapped_column(String(255), nullable=False)
    command: Mapped[str] = mapped_column(Text, nullable=False)
    sanitized_command: Mapped[str] = mapped_column(Text, nullable=False)
    exit_code: Mapped[int] = mapped_column(Integer, nullable=False)
    output_preview: Mapped[str | None] = mapped_column(Text)
    duration_ms: Mapped[int] = mapped_column(Integer, nullable=False)
    risk_level: Mapped[str] = mapped_column(String(20), nullable=False)
    needed_approval: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class SupervisorTaskLogModel(Base):
    """Storage model for structured Supervisor status log events."""
    __tablename__ = "supervisor_status_logs"
    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    task_id: Mapped[str] = mapped_column(String(100), nullable=False, index=True)
    seq: Mapped[int] = mapped_column(Integer, nullable=False)
    event_type: Mapped[str] = mapped_column(String(50), nullable=False)
    step_id: Mapped[str | None] = mapped_column(String(100))
    data: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


# ---- RIP Pods Models ----


class FeaturePodModel(Base):
    """Feature Pod — isolated engineering team workspace."""

    __tablename__ = "feature_pods"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    owner_user_id: Mapped[str] = mapped_column(String(255), nullable=False)
    project_id: Mapped[str | None] = mapped_column(String(255))
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    goal_id: Mapped[UUIDType | None] = mapped_column(PortableUUID)
    goal_description: Mapped[str | None] = mapped_column(Text)
    template_id: Mapped[UUIDType | None] = mapped_column(PortableUUID)
    branch_name: Mapped[str] = mapped_column(String(255), nullable=False)
    status: Mapped[str] = mapped_column(String(20), default="active")  # active, paused, archived
    token_budget: Mapped[int | None] = mapped_column(Integer)
    spend_limit_usd: Mapped[float | None] = mapped_column(Float)
    spend_to_date_usd: Mapped[float] = mapped_column(Float, default=0.0)
    llm_provider: Mapped[str] = mapped_column(String(50), default="google")
    llm_model: Mapped[str] = mapped_column(String(100), default="gemini-2.5-flash")
    llm_api_key_ref: Mapped[str | None] = mapped_column(String(120), ForeignKey("source_credentials.ref", ondelete="SET NULL"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )
    archived_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class PodContextScopeModel(Base):
    """Context scope definition for a feature pod."""

    __tablename__ = "pod_context_scopes"

    pod_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("feature_pods.id", ondelete="CASCADE"), primary_key=True)
    pinned_files: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    pinned_entities: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    auto_expand_hops: Mapped[int] = mapped_column(Integer, default=2)
    refresh_policy: Mapped[str] = mapped_column(String(20), default="live")  # snapshot, live


class PodSourceModel(Base):
    """MCP sources attached to a feature pod."""

    __tablename__ = "pod_sources"
    __table_args__ = (UniqueConstraint("pod_id", "source_id", name="uq_pod_source"),)

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    pod_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("feature_pods.id", ondelete="CASCADE"), nullable=False)
    source_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("registered_sources.id", ondelete="CASCADE"), nullable=False)


class PodAgentModel(Base):
    """Standing agents within a pod (Lead, Supervisor)."""

    __tablename__ = "pod_agents"
    __table_args__ = (UniqueConstraint("pod_id", "role", name="uq_pod_agent_role"),)

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    pod_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("feature_pods.id", ondelete="CASCADE"), nullable=False)
    role: Mapped[str] = mapped_column(String(20), nullable=False)  # lead, supervisor, worker
    name: Mapped[str | None] = mapped_column(String(255))
    avatar_icon: Mapped[str | None] = mapped_column(String(50))
    llm_provider: Mapped[str | None] = mapped_column(String(50))
    llm_model: Mapped[str | None] = mapped_column(String(100))
    attached_tools: Mapped[list[str]] = mapped_column(PortableArray(Text), default=list)
    system_prompt: Mapped[str | None] = mapped_column(Text)
    ui_position: Mapped[dict | None] = mapped_column(JSON, default=None)


class PodThreadMessageModel(Base):
    """Standing conversation thread for a pod."""

    __tablename__ = "pod_thread_messages"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    pod_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("feature_pods.id", ondelete="CASCADE"), nullable=False, index=True)
    role: Mapped[str] = mapped_column(String(20), nullable=False)  # user, lead, supervisor, system
    content: Mapped[str] = mapped_column(Text, nullable=False)
    metadata_json: Mapped[dict] = mapped_column(JSON, default=dict)
    tokens_used: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class WorkerRunModel(Base):
    """Ephemeral worker executions within a pod."""

    __tablename__ = "worker_runs"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    pod_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("feature_pods.id", ondelete="CASCADE"), nullable=False, index=True)
    assigned_pod_agent_id: Mapped[UUIDType | None] = mapped_column(PortableUUID, ForeignKey("pod_agents.id", ondelete="SET NULL"))
    parent_run_id: Mapped[UUIDType | None] = mapped_column(PortableUUID, ForeignKey("worker_runs.id", ondelete="CASCADE"))
    subtask: Mapped[str] = mapped_column(Text, nullable=False)
    interrupt_messages: Mapped[list[dict]] = mapped_column(JSON, default=list)
    status: Mapped[str] = mapped_column(String(20), default="running")  # running, completed, failed, stuck
    ui_position: Mapped[dict | None] = mapped_column(JSON, default=None)
    tool_calls_json: Mapped[list[dict]] = mapped_column(JSON, default=list)
    diff_produced: Mapped[str | None] = mapped_column(Text)
    supervisor_verdict: Mapped[str | None] = mapped_column(String(30))  # approved, changes_requested, flagged
    heartbeat_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class DiffReviewModel(Base):
    """Hunk-level diff reviews for worker runs."""

    __tablename__ = "diff_reviews"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    worker_run_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("worker_runs.id", ondelete="CASCADE"), nullable=False, index=True)
    file_path: Mapped[str] = mapped_column(Text, nullable=False)
    hunk_index: Mapped[int] = mapped_column(Integer, nullable=False)
    hunk_diff: Mapped[str] = mapped_column(Text, nullable=False)
    reasoning: Mapped[str | None] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(20), default="pending")  # pending, accepted, rejected
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class PodTemplateModel(Base):
    """Reusable Pod presets."""

    __tablename__ = "pod_templates"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    owner_user_id: Mapped[str | None] = mapped_column(String(255))
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    description: Mapped[str | None] = mapped_column(Text)
    default_role_config: Mapped[dict] = mapped_column(JSON, default=dict)
    is_system_template: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class PodFileLockModel(Base):
    """Soft locks on files touched by active pods."""

    __tablename__ = "pod_file_locks"
    __table_args__ = (UniqueConstraint("file_path", name="uq_pod_file_lock"),)

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    pod_id: Mapped[UUIDType] = mapped_column(PortableUUID, ForeignKey("feature_pods.id", ondelete="CASCADE"), nullable=False)
    file_path: Mapped[str] = mapped_column(Text, nullable=False)
    locked_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))


class CustomAgentModel(Base):
    """Custom Agent Personas for the user's Agent Pool."""

    __tablename__ = "custom_agents"

    id: Mapped[UUIDType] = mapped_column(PortableUUID, primary_key=True, default=uuid4)
    owner_user_id: Mapped[str | None] = mapped_column(String(255), index=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    avatar_icon: Mapped[str] = mapped_column(String(100), default="psychology")
    role: Mapped[str] = mapped_column(String(50), default="worker")  # lead, worker, auditor, custom
    system_prompt: Mapped[str] = mapped_column(Text, nullable=False)
    llm_provider: Mapped[str] = mapped_column(String(80), default="google")
    llm_model: Mapped[str] = mapped_column(String(120), default="gemini-2.5-flash")
    spend_limit_usd: Mapped[float] = mapped_column(Float, default=2.0)
    max_tokens_per_run: Mapped[int] = mapped_column(Integer, default=8192)
    attached_tools: Mapped[list[str]] = mapped_column(JSON, default=list)
    is_preset: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
    )