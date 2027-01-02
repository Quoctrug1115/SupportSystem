"""longer notes: a mask such as [PASSWORD] may need more space than what it hides"""

import sqlalchemy as sa
from alembic import op

revision = '0002'
down_revision = '0001'


def upgrade() -> None:
    for table in ('cases', 'runs'):
        op.alter_column(table, 'note', type_=sa.Text(), existing_type=sa.String(length=500), existing_nullable=True)


def downgrade() -> None:
    for table in ('cases', 'runs'):
        op.alter_column(table, 'note', type_=sa.String(length=500), existing_type=sa.Text(), existing_nullable=True, postgresql_using='left(note, 500)')
