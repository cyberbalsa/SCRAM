"""Attack executor that runs tools with difficulty-based timing and logging."""

import subprocess
import shlex
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, List, Optional

from .difficulty import DifficultyProfile
from .logging import AttackLogger, AttackStep


@dataclass
class AttackResult:
    """Result of executing an attack."""
    success: bool
    output: str
    return_code: int
    command: str


class AttackExecutor:
    """Executes attacks with proper timing, logging, and difficulty adjustments."""

    VENV_PATH = "/opt/attack-sim/venv/bin"

    def __init__(
        self,
        difficulty: DifficultyProfile,
        logger: AttackLogger,
        dry_run: bool = False,
        output_callback: Optional[Callable[[str], None]] = None,
    ):
        self.difficulty = difficulty
        self.logger = logger
        self.dry_run = dry_run
        self.output_callback = output_callback or print

    def _get_tool_path(self, tool: str) -> str:
        """Get full path to tool in venv."""
        # Map common tool names to their script names
        tool_map = {
            "GetUserSPNs": "GetUserSPNs.py",
            "GetNPUsers": "GetNPUsers.py",
            "secretsdump": "secretsdump.py",
            "getTGT": "getTGT.py",
            "getST": "getST.py",
            "psexec": "psexec.py",
            "wmiexec": "wmiexec.py",
            "certipy": "certipy",
            "bloodhound-python": "bloodhound-python",
        }
        script = tool_map.get(tool, tool)
        return f"{self.VENV_PATH}/{script}"

    def run(
        self,
        technique_id: str,
        technique_name: str,
        tool: str,
        args: List[str],
        delay_before: bool = True,
        delay_after: bool = True,
        delay_multiplier: float = 1.0,
    ) -> AttackResult:
        """
        Execute an attack tool.

        Args:
            technique_id: MITRE ATT&CK technique ID (e.g., T1558.003)
            technique_name: Human-readable technique name
            tool: Tool name (e.g., GetUserSPNs)
            args: Command-line arguments
            delay_before: Whether to delay before execution
            delay_after: Whether to delay after execution
            delay_multiplier: Multiply delays by this factor
        """
        # Add difficulty-based flags
        tool_category = "impacket" if tool in ["GetUserSPNs", "GetNPUsers", "secretsdump", "psexec"] else tool
        extra_flags = self.difficulty.get_tool_flags(tool_category)

        # Build command
        tool_path = self._get_tool_path(tool)
        full_args = extra_flags + args
        command = f"{tool_path} {' '.join(shlex.quote(a) for a in full_args)}"

        self.output_callback(f"[*] {technique_id}: {technique_name}")
        self.output_callback(f"    Tool: {tool}")

        # Pre-execution delay
        if delay_before:
            delay = self.difficulty.delay(delay_multiplier)
            self.output_callback(f"    Waiting {delay:.1f}s...")

        # Execute or simulate
        if self.dry_run:
            self.output_callback(f"    [DRY RUN] Would execute: {command}")
            result = AttackResult(
                success=True,
                output="[DRY RUN]",
                return_code=0,
                command=command,
            )
        else:
            self.output_callback(f"    Executing: {tool} ...")
            try:
                proc = subprocess.run(
                    command,
                    shell=True,
                    capture_output=True,
                    text=True,
                    timeout=300,
                )
                result = AttackResult(
                    success=proc.returncode == 0,
                    output=proc.stdout + proc.stderr,
                    return_code=proc.returncode,
                    command=command,
                )
            except subprocess.TimeoutExpired:
                result = AttackResult(
                    success=False,
                    output="Command timed out after 300s",
                    return_code=-1,
                    command=command,
                )
            except Exception as e:
                result = AttackResult(
                    success=False,
                    output=str(e),
                    return_code=-1,
                    command=command,
                )

        # Log the step
        self.logger.log_step(
            technique_id=technique_id,
            technique_name=technique_name,
            tool=tool,
            command=command,
            success=result.success,
            output=result.output[:1000],  # Truncate long output
        )

        status = "✓" if result.success else "✗"
        self.output_callback(f"    Result: {status}")

        # Post-execution delay
        if delay_after:
            delay = self.difficulty.delay(delay_multiplier)
            self.output_callback(f"    Waiting {delay:.1f}s...")

        return result

    def run_raw(
        self,
        command: str,
        description: str,
        technique_id: str = "N/A",
    ) -> AttackResult:
        """Run a raw shell command (for non-tool operations)."""
        self.output_callback(f"[*] {description}")

        if self.dry_run:
            self.output_callback(f"    [DRY RUN] Would execute: {command}")
            return AttackResult(True, "[DRY RUN]", 0, command)

        try:
            proc = subprocess.run(
                command,
                shell=True,
                capture_output=True,
                text=True,
                timeout=60,
            )
            success = proc.returncode == 0
            self.output_callback(f"    Result: {'✓' if success else '✗'}")
            return AttackResult(success, proc.stdout + proc.stderr, proc.returncode, command)
        except Exception as e:
            self.output_callback(f"    Result: ✗ ({e})")
            return AttackResult(False, str(e), -1, command)
