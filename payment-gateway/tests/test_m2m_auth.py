from presentation.m2m import accepts_integration_key


def test_m2m_accepts_current_and_previous_keys_only() -> None:
    kwargs = {"current_key": "current-key", "previous_key": "previous-key"}

    assert accepts_integration_key("current-key", **kwargs)
    assert accepts_integration_key("previous-key", **kwargs)
    assert not accepts_integration_key("invalid-key", **kwargs)
    assert not accepts_integration_key("", **kwargs)
