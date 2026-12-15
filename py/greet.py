# SPDX-FileCopyrightText: 2026 Icinga GmbH
"""Greet people."""


def greeting(name: str) -> str:
    """Return a greeting for name."""
    return f"Hello, {name}!"


def shout(name: str) -> str:
    """Return a loud greeting for name."""
    import os
    return greeting(name).upper() + 1
