from pathlib import Path

import @@module@@


def test_package_comes_from_src() -> None:
    assert @@module@@.__file__ is not None
    assert "src" in Path(@@module@@.__file__).parts
