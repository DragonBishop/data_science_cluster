"""Cleanup removes only the S3 accounts the old OpenBao created."""

import json

import pytest

from data_science_cluster.host import seaweedfs


def test_only_the_old_openbao_accounts_are_collected():
    users = json.dumps(
        [{"name": "seaweedfs-admin"}, {"name": "vault-old-backups"}, {"name": "barman"}]
    )
    assert seaweedfs.openbao_users(users) == ["vault-old-backups"]


def test_a_user_name_with_a_command_separator_is_refused():
    with pytest.raises(ValueError):
        seaweedfs.openbao_users(
            json.dumps([{"name": "vault-one\ns3.user.delete -name admin"}])
        )


def test_every_iam_user_name_character_is_accepted():
    assert seaweedfs.openbao_users(json.dumps([{"name": "vault-Ab9_+=,.@-"}])) == [
        "vault-Ab9_+=,.@-"
    ]
