"""Error types. Every failure raised by the tooling is a CartesError subclass."""


class CartesError(Exception):
    """A release operation cannot continue."""


class ConfigError(CartesError):
    """Configuration is missing or invalid."""


class CommandError(CartesError):
    """An external command failed."""

    def __init__(self, args: list[str], returncode: int, stderr: str) -> None:
        tail = stderr.strip().splitlines()[-5:]
        super().__init__(
            f"command failed with exit status {returncode}: {' '.join(args)}"
            + (f"\n  {'\n  '.join(tail)}" if tail else "")
        )
        self.cmd = args
        self.returncode = returncode
        self.stderr = stderr


class IntegrityError(CartesError):
    """An input or artifact does not match its recorded identity."""


class StateError(CartesError):
    """A release stage was invoked out of order or against stale results."""


class ConflictError(CartesError):
    """A published asset conflicts with the artifact being released."""
