"""A condition matches only when it is True."""

from data_science_cluster.cluster.conditions import has_condition


def test_conditions_require_a_true_matching_type():
    resource = {
        "status": {
            "conditions": [
                {"type": "Ready", "status": "False"},
                {"type": "Failed", "status": "True"},
            ]
        }
    }
    assert has_condition(resource, "Complete", "Failed")
    assert not has_condition(resource, "Ready")
    assert not has_condition({}, "Ready")
