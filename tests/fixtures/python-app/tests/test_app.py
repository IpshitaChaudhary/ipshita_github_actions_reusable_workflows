from app import slugify


def test_slugify_joins_words():
    assert slugify("Hello  Big World") == "hello-big-world"


def test_slugify_empty():
    assert slugify("   ") == ""
