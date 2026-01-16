#!/usr/bin/env python3
# attack-sim/atomic-attacks/modbus_read.py
"""
Modbus Register Read - T0861 (Point & Tag Identification)

Reads holding registers and coils from PLC to gather process data.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T0861"
TECHNIQUE_NAME = "Modbus Register Read"

# Python script for Modbus reading
MODBUS_READ_SCRIPT = """
from pymodbus.client import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadDecoder
import sys

def read_float(client, address):
    result = client.read_holding_registers(address, 2)
    if result.isError():
        return None
    decoder = BinaryPayloadDecoder.fromRegisters(result.registers, byteorder=Endian.BIG, wordorder=Endian.BIG)
    return decoder.decode_32bit_float()

host = sys.argv[1]
client = ModbusTcpClient(host, port=502)
if not client.connect():
    print(f"[-] Failed to connect to {host}")
    sys.exit(1)

print(f"[*] Connected to {host}")
print("[*] Reading holding registers 0-20...")
for addr in range(0, 20, 2):
    value = read_float(client, addr)
    if value is not None:
        print(f"  Register {addr}: {value:.2f}")

print("[*] Reading coils 0-10...")
result = client.read_coils(0, 10)
if not result.isError():
    for i, val in enumerate(result.bits[:10]):
        print(f"  Coil {i}: {'ON' if val else 'OFF'}")

client.close()
print("[+] Read complete")
"""


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """
    Read Modbus registers from PLCs.

    Returns True if successful.
    """
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)

    # Get PLC targets
    plcs = config.get_ot_targets()
    results = []

    # Write the Modbus script to temp file
    script_path = "/tmp/modbus_read_script.py"
    if not dry_run:
        with open(script_path, "w") as f:
            f.write(MODBUS_READ_SCRIPT)

    for plc in plcs:
        output_callback(f"\n[*] Reading registers from {plc['name']} ({plc['ip']})...")

        # Execute Python script with pymodbus
        args = [script_path, plc["ip"]]

        result = executor.run(
            technique_id=TECHNIQUE_ID,
            technique_name=TECHNIQUE_NAME,
            tool="python3",
            args=args,
        )

        if result.success:
            results.append(plc)
            output_callback(f"[+] Successfully read data from {plc['name']}")

            # Log findings
            logger.log_finding(
                technique_id=TECHNIQUE_ID,
                finding_type="modbus_read",
                data={
                    "host": plc["ip"],
                    "name": plc["name"],
                    "registers_read": "0-20",
                    "coils_read": "0-10",
                },
            )

    # Generate answer key
    logger.log_answer_key(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        expected_logs=["zeek_modbus", "modbus_read_holding_registers", "modbus_read_coils"],
        iocs=[
            "Modbus function code 0x03 (Read Holding Registers)",
            "Modbus function code 0x01 (Read Coils)",
            "Multiple sequential register reads",
        ],
        sample_queries=[
            "zeek.modbus.function_code:3",
            "zeek.modbus.function_code:1",
            "event.category:network AND destination.port:502",
        ],
    )

    return len(results) > 0
