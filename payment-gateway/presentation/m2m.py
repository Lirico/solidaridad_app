"""Validation for the API-to-gateway integration key."""

from hmac import compare_digest


def accepts_integration_key(
    supplied_key: str,
    *,
    current_key: str | None,
    previous_key: str | None,
) -> bool:
    """Accept a current or temporary previous key without timing leaks."""
    return any(
        compare_digest(supplied_key, candidate)
        for candidate in (current_key, previous_key)
        if candidate
    )
