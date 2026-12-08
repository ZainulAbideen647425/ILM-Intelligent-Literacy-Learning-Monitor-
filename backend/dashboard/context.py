"""Template context shared by every dashboard page."""

from api.scoring import model


def screening_model(request) -> dict:
    """Warns on every page while results come from the synthetic-data model."""
    try:
        m = model()
    except (OSError, ValueError, KeyError):
        return {"model_prototype": False}
    return {"model_prototype": m.trained_on != "pilot", "model_version": m.version}
