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
