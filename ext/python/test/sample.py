#!/usr/bin/env python3
"""A module docstring
that runs over lines, with a "quote" and a # that is no comment."""
from __future__ import annotations

import re
from dataclasses import dataclass, field

MAX_RETRIES = 3
MASK = 0xFF_FF & 0b1010 | 0o17
RATE = 1_000.5e-3 + 2.5E+10 + 10j + .5
SPAN = 0x1E+2


@dataclass(frozen=True)
class Point:
    '''A point, said in the other
    kind of triple quote.'''
    x: float = 0.0
    y: float = 0.0
    tags: list[str] = field(default_factory=list)

    @property
    def norm(self) -> float:
        return (self.x ** 2 + self.y ** 2) ** 0.5

    def tuple(self) -> tuple[float, float]:
        return self.x, self.y

    @staticmethod
    def parse(text: str) -> "Point | None":
        found = re.match(r"(\d+),\s*(\d+)\"?", text)
        if found is None or not text:
            return None
        return Point(float(found.group(1)), float(found[2]))


def describe(p: Point, *, sep: str = ', ', raw: bytes = b'\x00\'') -> str:
    path = R'C:\dir' + rb"\n" + Rb'''raw
    bytes''' if raw else u"plain"
    label = f"{p.x!r}{sep}{p.y:>8.2f}" + F'{len(p.tags)} tags' + rf"\d{p.x}"
    inner = f"{d["key"]} is a quote inside a field"
    return label  # a comment after code, with a "quote"


async def fetch(urls: dict[str, int]) -> list[bytes]:
    out = []
    async with open_session() as session:
        for url, tries in urls.items():
            try:
                out.append(await session.get(url, timeout=tries * 1.5))
            except (TimeoutError, ValueError) as err:
                raise RuntimeError(f"failed {url}") from err
            finally:
                pass
    return sorted(out, key=lambda b: len(b))


def shape(command, grid, weights):
    match command:
        case ["go", direction] if direction in {"n", "s"}:
            kind = type(direction)
        case _:
            kind = NotImplemented
    type Grid = list[list[int]]
    total = grid @ weights
    spread = grid@weights
    lookup = {1: "one", **{k: v for k, v in enumerate("ab")}}
    assert isinstance(total, int) and total >= 0, 'never negative'
    global MAX_RETRIES
    while (n := MAX_RETRIES - 1) > 0 and total is not None:
        del lookup[n]
        continue
    pattern = re.compile(r"\w+", flags=re.IGNORECASE)
    found = dict(id=len(grid), type=command.type, words=pattern.findall(command.id))
    return kind, found, Ellipsis, True, lambda: (yield)
