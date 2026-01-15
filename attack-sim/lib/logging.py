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
