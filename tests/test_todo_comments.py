"""Checks that remaining TODO markers describe genuine extension points.

The challenge template includes TODO guidance in its Docker teaching files.
The completed Terraform modules and Moodle entrypoint are deliverables, so
they must be implemented rather than contain placeholder TODOs.
"""

from pathlib import Path

from hypothesis import given, settings
from hypothesis import strategies as st

REPO_ROOT = Path(__file__).parent.parent
DOCKER_GUIDANCE_FILES = [
    REPO_ROOT / "docker" / "Dockerfile",
    REPO_ROOT / "docker" / "docker-compose.yml",
    REPO_ROOT / "docker" / ".env.example",
]
IMPLEMENTED_FILES = [
    *sorted((REPO_ROOT / "terraform").rglob("*.tf")),
    REPO_ROOT / "terraform" / "modules" / "compute" / "user_data.sh",
    REPO_ROOT / "docker" / "docker-entrypoint.sh",
]


@given(path=st.sampled_from(DOCKER_GUIDANCE_FILES))
@settings(max_examples=100)
def test_docker_guides_keep_extension_todos(path: Path) -> None:
    """Template Docker files retain TODO guidance for student customization."""
    assert path.is_file()
    assert "# TODO:" in path.read_text(encoding="utf-8", errors="replace")


@given(path=st.sampled_from(IMPLEMENTED_FILES))
@settings(max_examples=100)
def test_completed_implementation_has_no_placeholder_todos(path: Path) -> None:
    """Completed Terraform and entrypoint files contain no TODO stubs."""
    assert path.is_file()
    content = path.read_text(encoding="utf-8", errors="replace")
    assert "TODO:" not in content
