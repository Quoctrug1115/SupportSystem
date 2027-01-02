"""first tables"""

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = '0001'
down_revision = None


def upgrade() -> None:
    op.create_table('dataset_versions',
    sa.Column('version', sa.String(length=40), nullable=False),
    sa.Column('manifest', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.PrimaryKeyConstraint('version', name=op.f('pk_dataset_versions'))
    )
    op.create_table('samples',
    sa.Column('id', sa.String(length=10), nullable=False),
    sa.Column('title', sa.String(length=120), nullable=False),
    sa.Column('text', sa.Text(), nullable=False),
    sa.Column('source', sa.String(length=10), nullable=False),
    sa.Column('scenario', sa.String(length=4), nullable=True),
    sa.Column('msg_id', sa.String(length=20), nullable=True),
    sa.Column('label', sa.String(length=4), nullable=True),
    sa.Column('translation', sa.Text(), nullable=True),
    sa.CheckConstraint("label IN ('ham', 'spam')", name=op.f('ck_samples_label')),
    sa.CheckConstraint("source IN ('uci_test', 'made_up')", name=op.f('ck_samples_source')),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_samples'))
    )
    op.create_table('users',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('username', sa.String(length=40), nullable=False),
    sa.Column('name', sa.String(length=80), nullable=False),
    sa.Column('role', sa.String(length=10), nullable=False),
    sa.Column('password_hash', sa.Text(), nullable=False),
    sa.Column('active', sa.Boolean(), server_default='true', nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.CheckConstraint("role IN ('viewer', 'analyst', 'admin')", name=op.f('ck_users_role')),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_users')),
    sa.UniqueConstraint('username', name=op.f('uq_users_username'))
    )
    op.create_table('audit_log',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('user_id', sa.Integer(), nullable=True),
    sa.Column('username', sa.String(length=40), nullable=True),
    sa.Column('action', sa.String(length=40), nullable=False),
    sa.Column('target', sa.String(length=40), nullable=True),
    sa.Column('detail', postgresql.JSONB(astext_type=sa.Text()), server_default='{}', nullable=False),
    sa.ForeignKeyConstraint(['user_id'], ['users.id'], name=op.f('fk_audit_log_user_id'), ondelete='SET NULL'),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_audit_log'))
    )
    op.create_index(op.f('ix_audit_log_action'), 'audit_log', ['action'], unique=False)
    op.create_index(op.f('ix_audit_log_at'), 'audit_log', ['at'], unique=False)
    op.create_table('messages',
    sa.Column('id', sa.String(length=20), nullable=False),
    sa.Column('dataset_version', sa.String(length=40), nullable=False),
    sa.Column('label', sa.String(length=4), nullable=False),
    sa.Column('text', sa.Text(), nullable=False),
    sa.CheckConstraint("label IN ('ham', 'spam')", name=op.f('ck_messages_label')),
    sa.ForeignKeyConstraint(['dataset_version'], ['dataset_versions.version'], name=op.f('fk_messages_dataset_version')),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_messages'))
    )
    op.create_table('model_versions',
    sa.Column('version', sa.String(length=20), nullable=False),
    sa.Column('dataset_version', sa.String(length=40), nullable=False),
    sa.Column('default_model', sa.String(length=10), nullable=False),
    sa.Column('low', sa.Double(), nullable=False),
    sa.Column('high', sa.Double(), nullable=False),
    sa.Column('report', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.ForeignKeyConstraint(['dataset_version'], ['dataset_versions.version'], name=op.f('fk_model_versions_dataset_version')),
    sa.PrimaryKeyConstraint('version', name=op.f('pk_model_versions'))
    )
    op.create_table('ruleset_revisions',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('version', sa.String(length=20), nullable=False),
    sa.Column('settings', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.Column('note', sa.String(length=200), nullable=True),
    sa.Column('created_by', sa.Integer(), nullable=True),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.ForeignKeyConstraint(['created_by'], ['users.id'], name=op.f('fk_ruleset_revisions_created_by'), ondelete='SET NULL'),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_ruleset_revisions')),
    sa.UniqueConstraint('version', name=op.f('uq_ruleset_revisions_version'))
    )
    op.create_table('sessions',
    sa.Column('id', sa.String(length=32), nullable=False),
    sa.Column('user_id', sa.Integer(), nullable=False),
    sa.Column('client', sa.String(length=10), nullable=False),
    sa.Column('refresh_number', sa.Integer(), server_default='1', nullable=False),
    sa.Column('refreshed_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
    sa.Column('revoked_at', sa.DateTime(timezone=True), nullable=True),
    sa.CheckConstraint("client IN ('web', 'mobile', 'docs')", name=op.f('ck_sessions_client')),
    sa.ForeignKeyConstraint(['user_id'], ['users.id'], name=op.f('fk_sessions_user_id'), ondelete='CASCADE'),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_sessions'))
    )
    op.create_index(op.f('ix_sessions_user_id'), 'sessions', ['user_id'], unique=False)
    op.create_table('runs',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('owner_id', sa.Integer(), nullable=True),
    sa.Column('parent_id', sa.Integer(), nullable=True),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('seed', sa.Integer(), nullable=False),
    sa.Column('size', sa.Integer(), nullable=False),
    sa.Column('spam_rate', sa.Double(), nullable=False),
    sa.Column('model', sa.String(length=10), nullable=False),
    sa.Column('low', sa.Double(), nullable=False),
    sa.Column('high', sa.Double(), nullable=False),
    sa.Column('cost_missed_spam', sa.Double(), nullable=False),
    sa.Column('cost_false_alarm', sa.Double(), nullable=False),
    sa.Column('cost_manual_review', sa.Double(), nullable=False),
    sa.Column('model_version', sa.String(length=20), nullable=False),
    sa.Column('ruleset_version', sa.String(length=20), nullable=False),
    sa.Column('summary', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.Column('fingerprint', sa.String(length=16), nullable=False),
    sa.Column('duration_ms', sa.Double(), nullable=False),
    sa.Column('note', sa.String(length=500), nullable=True),
    sa.CheckConstraint("model IN ('nb', 'logreg', 'svm')", name=op.f('ck_runs_model')),
    sa.CheckConstraint('low <= high', name=op.f('ck_runs_thresholds')),
    sa.ForeignKeyConstraint(['model_version'], ['model_versions.version'], name=op.f('fk_runs_model_version')),
    sa.ForeignKeyConstraint(['owner_id'], ['users.id'], name=op.f('fk_runs_owner_id'), ondelete='CASCADE'),
    sa.ForeignKeyConstraint(['parent_id'], ['runs.id'], name=op.f('fk_runs_parent_id'), ondelete='SET NULL'),
    sa.ForeignKeyConstraint(['ruleset_version'], ['ruleset_revisions.version'], name=op.f('fk_runs_ruleset_version')),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_runs'))
    )
    op.create_index(op.f('ix_runs_fingerprint'), 'runs', ['fingerprint'], unique=False)
    op.create_index(op.f('ix_runs_owner_id'), 'runs', ['owner_id'], unique=False)
    op.create_table('cases',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('owner_id', sa.Integer(), nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('sample_id', sa.String(length=10), nullable=True),
    sa.Column('run_id', sa.Integer(), nullable=True),
    sa.Column('msg_id', sa.String(length=20), nullable=True),
    sa.Column('text', sa.Text(), nullable=True),
    sa.Column('phrases', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.Column('signs', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.Column('language', sa.String(length=8), nullable=False),
    sa.Column('level', sa.String(length=12), nullable=False),
    sa.Column('score', sa.Integer(), nullable=True),
    sa.Column('probability', sa.Double(), nullable=True),
    sa.Column('scores', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.Column('why_insufficient', sa.String(length=20), nullable=True),
    sa.Column('points', sa.Integer(), nullable=False),
    sa.Column('warned', sa.Boolean(), nullable=False),
    sa.Column('recommendation', sa.String(length=20), nullable=False),
    sa.Column('model', sa.String(length=10), nullable=False),
    sa.Column('low', sa.Double(), nullable=False),
    sa.Column('high', sa.Double(), nullable=False),
    sa.Column('model_version', sa.String(length=20), nullable=False),
    sa.Column('ruleset_version', sa.String(length=20), nullable=False),
    sa.Column('decision', sa.String(length=10), server_default='pending', nullable=False),
    sa.Column('note', sa.String(length=500), nullable=True),
    sa.CheckConstraint("decision IN ('pending', 'safe', 'spam', 'checking')", name=op.f('ck_cases_decision')),
    sa.CheckConstraint("language IN ('en', 'vi', 'unknown')", name=op.f('ck_cases_language')),
    sa.CheckConstraint("level IN ('low', 'uncertain', 'high', 'insufficient')", name=op.f('ck_cases_level')),
    sa.CheckConstraint("recommendation IN ('no_action', 'review', 'verify_source', 'caution', 'caution_verify')", name=op.f('ck_cases_recommendation')),
    sa.ForeignKeyConstraint(['model_version'], ['model_versions.version'], name=op.f('fk_cases_model_version')),
    sa.ForeignKeyConstraint(['owner_id'], ['users.id'], name=op.f('fk_cases_owner_id'), ondelete='CASCADE'),
    sa.ForeignKeyConstraint(['ruleset_version'], ['ruleset_revisions.version'], name=op.f('fk_cases_ruleset_version')),
    sa.ForeignKeyConstraint(['run_id'], ['runs.id'], name=op.f('fk_cases_run_id'), ondelete='SET NULL'),
    sa.ForeignKeyConstraint(['sample_id'], ['samples.id'], name=op.f('fk_cases_sample_id'), ondelete='SET NULL'),
    sa.PrimaryKeyConstraint('id', name=op.f('pk_cases'))
    )
    op.create_index(op.f('ix_cases_owner_id_id'), 'cases', ['owner_id', 'id'], unique=False)
    op.create_table('run_items',
    sa.Column('run_id', sa.Integer(), nullable=False),
    sa.Column('position', sa.Integer(), nullable=False),
    sa.Column('at_seconds', sa.Integer(), nullable=False),
    sa.Column('msg_id', sa.String(length=20), nullable=False),
    sa.Column('language', sa.String(length=8), nullable=False),
    sa.Column('level', sa.String(length=12), nullable=False),
    sa.Column('score', sa.Integer(), nullable=True),
    sa.Column('warned', sa.Boolean(), nullable=False),
    sa.Column('points', sa.Integer(), nullable=False),
    sa.Column('signs', postgresql.ARRAY(sa.Text()), nullable=False),
    sa.Column('recommendation', sa.String(length=20), nullable=False),
    sa.CheckConstraint("language IN ('en', 'vi', 'unknown')", name=op.f('ck_run_items_language')),
    sa.CheckConstraint("level IN ('low', 'uncertain', 'high', 'insufficient')", name=op.f('ck_run_items_level')),
    sa.CheckConstraint("recommendation IN ('no_action', 'review', 'verify_source', 'caution', 'caution_verify')", name=op.f('ck_run_items_recommendation')),
    sa.ForeignKeyConstraint(['msg_id'], ['messages.id'], name=op.f('fk_run_items_msg_id')),
    sa.ForeignKeyConstraint(['run_id'], ['runs.id'], name=op.f('fk_run_items_run_id'), ondelete='CASCADE'),
    sa.PrimaryKeyConstraint('run_id', 'position', name=op.f('pk_run_items'))
    )


def downgrade() -> None:
    op.drop_table('run_items')
    op.drop_index(op.f('ix_cases_owner_id_id'), table_name='cases')
    op.drop_table('cases')
    op.drop_index(op.f('ix_runs_owner_id'), table_name='runs')
    op.drop_index(op.f('ix_runs_fingerprint'), table_name='runs')
    op.drop_table('runs')
    op.drop_index(op.f('ix_sessions_user_id'), table_name='sessions')
    op.drop_table('sessions')
    op.drop_table('ruleset_revisions')
    op.drop_table('model_versions')
    op.drop_table('messages')
    op.drop_index(op.f('ix_audit_log_at'), table_name='audit_log')
    op.drop_index(op.f('ix_audit_log_action'), table_name='audit_log')
    op.drop_table('audit_log')
    op.drop_table('users')
    op.drop_table('samples')
    op.drop_table('dataset_versions')
