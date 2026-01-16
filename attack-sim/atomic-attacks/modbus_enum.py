#!/usr/bin/env python3
# attack-sim/atomic-attacks/modbus_enum.py
"""
Modbus Device Enumeration - T0846 (Remote System Discovery)

Scans network for Modbus devices and enumerates function codes.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T0846"
TECHNIQUE_NAME = "Modbus Enumeration"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """
    Enumerate Modbus devices on OT network.

    Returns True if successful.
    """
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)

    # Get PLC targets from config
    plcs = config.get_ot_targets()
    results = []

    for plc in plcs:
        output_callback(f"\n[*] Scanning {plc['name']} ({plc['ip']})...")

        # Use nmap with Modbus scripts
        args = [
            "-sT", "-p", "502",
            "--script", "modbus-discover",
            "-oN", f"/tmp/modbus_enum_{plc['name']}.txt",
            plc["ip"],
        ]

        result = executor.run(
            technique_id=TECHNIQUE_ID,
            technique_name=TECHNIQUE_NAME,
            tool="nmap",
            args=args,
        )

        if result.success:
            results.append(plc)
            output_callback(f"[+] Found Modbus service on {plc['name']}")

            # Log findings
            logger.log_finding(
                technique_id=TECHNIQUE_ID,
                finding_type="modbus_device",
                data={
                    "host": plc["ip"],
                    "name": plc["name"],
                    "port": 502,
                },
            )

    # Generate answer key
    logger.log_answer_key(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        expected_logs=["zeek_modbus", "network_connection"],
        iocs=[f"Connection to port 502 from attack host"],
        sample_queries=[
            "event.category:network AND destination.port:502",
            "zeek.service:modbus",
        ],
    )

    return len(results) > 0
