"""Tiny module used as the Python fixture for the reusable workflows."""


def slugify(text: str) -> str:
    """Lower-case the text and join its words with single dashes."""
    return "-".join(text.lower().split())
