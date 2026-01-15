"""Difficulty profiles that adjust attack timing, verbosity, and cleanup behavior."""

import random
import time
from dataclasses import dataclass
from enum import Enum
from typing import Dict, List, Optional


class DifficultyLevel(Enum):
    EASY = "easy"
    MEDIUM = "medium"
    HARD = "hard"


@dataclass
class DifficultyConfig:
    """Configuration for a difficulty level."""
    min_delay: float  # seconds
    max_delay: float  # seconds
    verbose: bool
    cleanup: bool
    tool_flags: Dict[str, List[str]]  # tool_name -> extra flags


DIFFICULTY_CONFIGS: Dict[DifficultyLevel, DifficultyConfig] = {
    DifficultyLevel.EASY: DifficultyConfig(
        min_delay=1.0,
        max_delay=5.0,
        verbose=True,
        cleanup=False,
        tool_flags={
            "impacket": ["-debug"],
            "certipy": ["-debug"],
            "bloodhound": ["-v"],
        }
    ),
    DifficultyLevel.MEDIUM: DifficultyConfig(
        min_delay=5.0,
        max_delay=30.0,
        verbose=False,
        cleanup=False,
        tool_flags={
            "impacket": [],
            "certipy": [],
            "bloodhound": [],
        }
    ),
    DifficultyLevel.HARD: DifficultyConfig(
        min_delay=30.0,
        max_delay=120.0,
        verbose=False,
        cleanup=True,
        tool_flags={
            "impacket": [],
            "certipy": [],
            "bloodhound": [],
        }
    ),
}


class DifficultyProfile:
    """Manages difficulty-based behavior for attacks."""

    def __init__(self, level: str | DifficultyLevel):
        if isinstance(level, str):
            level = DifficultyLevel(level.lower())
        self.level = level
        self.config = DIFFICULTY_CONFIGS[level]

    def delay(self, multiplier: float = 1.0) -> float:
        """Sleep for a random duration based on difficulty. Returns actual sleep time."""
        sleep_time = random.uniform(
            self.config.min_delay * multiplier,
            self.config.max_delay * multiplier
        )
        time.sleep(sleep_time)
        return sleep_time

    def get_tool_flags(self, tool: str) -> List[str]:
        """Get extra CLI flags for a tool based on difficulty."""
        return self.config.tool_flags.get(tool, [])

    def should_cleanup(self) -> bool:
        """Whether to clean up artifacts after attack."""
        return self.config.cleanup

    def is_verbose(self) -> bool:
        """Whether to run tools in verbose mode."""
        return self.config.verbose

    def get_delay_range(self) -> tuple[float, float]:
        """Get the min/max delay range for display purposes."""
        return (self.config.min_delay, self.config.max_delay)
