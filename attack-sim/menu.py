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
    Select, Log, Rule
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
            ("bloodhound_collect", "T1087.002: BloodHound Collection", "Map domain attack paths"),
            ("adcs_enum", "T1649: ADCS Enumeration", "Find vulnerable certificate templates"),
        ],
        "Privilege Escalation": [
            ("adcs_esc1", "T1649: ADCS ESC1", "Exploit vulnerable certificate template"),
        ],
        "OT/ICS Attacks": [
            ("modbus_enum", "T0846: Modbus Enumeration", "Discover PLCs via Modbus protocol"),
            ("modbus_read", "T0861: Modbus Register Read", "Read process data from PLCs"),
            ("modbus_write", "T0855: Modbus Register Write", "Write commands to PLC registers"),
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
            "AS-REP -> Kerberoast -> ACL -> DA",
            "15-45 min",
        ),
        (
            "it_to_ot_pivot",
            "IT-to-OT Pivot",
            "Trust abuse -> OT lateral movement",
            "20-60 min",
        ),
        (
            "certificate_heist",
            "Certificate Heist",
            "ADCS ESC1 -> DA via certificate",
            "10-30 min",
        ),
        (
            "ot_sabotage",
            "OT Sabotage",
            "IT Foothold -> OT Discovery -> PLC Manipulation",
            "20-60 min",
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

        try:
            # Import the appropriate module
            import importlib.util
            if self.attack_type == "atomic":
                spec = importlib.util.spec_from_file_location(
                    self.attack_id,
                    Path(__file__).parent / "atomic-attacks" / f"{self.attack_id}.py"
                )
                module = importlib.util.module_from_spec(spec)
                spec.loader.exec_module(module)
            else:
                spec = importlib.util.spec_from_file_location(
                    self.attack_id,
                    Path(__file__).parent / "killchains" / f"{self.attack_id}.py"
                )
                module = importlib.util.module_from_spec(spec)
                spec.loader.exec_module(module)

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
