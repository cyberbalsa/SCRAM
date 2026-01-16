#!/usr/bin/env python3
"""
Radiation Monitoring Simulation for OpenPLC
Area radiation monitors for fuel handling building.
"""

import time
import random
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadBuilder

MODBUS_HOST = "127.0.0.1"
MODBUS_PORT = 502

# Holding Registers
REG_AREA1 = 0           # Area monitor 1 (mR/hr)
REG_AREA2 = 2           # Area monitor 2 (mR/hr)
REG_STACK = 4           # Stack monitor (mR/hr)
REG_EFFLUENT = 6        # Effluent rate (CFM)

# Coils
COIL_AREA1_ALARM = 0    # Area 1 high alarm
COIL_AREA2_ALARM = 1    # Area 2 high alarm
COIL_STACK_ALARM = 2    # Stack high alarm
COIL_EVAC = 3           # Evacuation signal

# Normal values
NORMAL_AREA = 0.5       # mR/hr
NORMAL_STACK = 0.1      # mR/hr
NORMAL_EFFLUENT = 1500  # CFM
AREA_ALARM_SETPOINT = 5.0
STACK_ALARM_SETPOINT = 2.0


class RadiationSimulation:
    def __init__(self):
        self.client = None
        self.area1 = NORMAL_AREA
        self.area2 = NORMAL_AREA
        self.stack = NORMAL_STACK
        self.effluent = NORMAL_EFFLUENT

    def connect(self):
        self.client = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT)
        return self.client.connect()

    def write_float(self, address, value):
        builder = BinaryPayloadBuilder(byteorder=Endian.BIG, wordorder=Endian.BIG)
        builder.add_32bit_float(value)
        payload = builder.to_registers()
        self.client.write_registers(address, payload)

    def simulate_step(self):
        # Normal background with occasional small spikes
        self.area1 = NORMAL_AREA + random.uniform(-0.1, 0.3)
        self.area2 = NORMAL_AREA + random.uniform(-0.1, 0.3)
        self.stack = NORMAL_STACK + random.uniform(-0.02, 0.05)
        self.effluent = NORMAL_EFFLUENT + random.uniform(-50, 50)

        # Ensure non-negative
        self.area1 = max(0.01, self.area1)
        self.area2 = max(0.01, self.area2)
        self.stack = max(0.001, self.stack)

        # Write to registers
        self.write_float(REG_AREA1, self.area1)
        self.write_float(REG_AREA2, self.area2)
        self.write_float(REG_STACK, self.stack)
        self.write_float(REG_EFFLUENT, self.effluent)

        # Update alarm coils based on readings
        self.client.write_coil(COIL_AREA1_ALARM, self.area1 > AREA_ALARM_SETPOINT)
        self.client.write_coil(COIL_AREA2_ALARM, self.area2 > AREA_ALARM_SETPOINT)
        self.client.write_coil(COIL_STACK_ALARM, self.stack > STACK_ALARM_SETPOINT)

    def run(self):
        if not self.connect():
            print("Failed to connect to Modbus server")
            return

        print("Radiation Monitoring Simulation Started")

        # Initialize alarms off
        self.client.write_coil(COIL_AREA1_ALARM, False)
        self.client.write_coil(COIL_AREA2_ALARM, False)
        self.client.write_coil(COIL_STACK_ALARM, False)
        self.client.write_coil(COIL_EVAC, False)

        while True:
            try:
                self.simulate_step()
                time.sleep(1)
            except KeyboardInterrupt:
                break
            except Exception as e:
                print(f"Simulation error: {e}")
                time.sleep(5)
                self.connect()

        self.client.close()


if __name__ == "__main__":
    sim = RadiationSimulation()
    sim.run()
