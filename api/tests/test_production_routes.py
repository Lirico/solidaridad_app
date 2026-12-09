from main import create_app
from presentation import create_router


def test_production_app_does_not_install_permissive_cors() -> None:
    app = create_app(create_router(), app_env="production")

    assert app.user_middleware == []
