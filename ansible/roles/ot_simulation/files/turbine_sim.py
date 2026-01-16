#!/usr/bin/env python3
"""
Turbine Auxiliaries Simulation for OpenPLC
Monitors turbine bearing health and lube oil system.
"""

import time
import random
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadBuilder

MODBUS_HOST = "127.0.0.1"
MODBUS_PORT = 502

# Holding Registers
REG_BEARING1_TEMP = 0   # Bearing 1 temperature (F)
REG_BEARING2_TEMP = 2   # Bearing 2 temperature (F)
REG_LUBE_PRESSURE = 4   # Lube oil pressure (PSI)
REG_LUBE_TEMP = 6       # Lube oil temperature (F)
REG_TURBINE_SPEED = 8   # Turbine speed (RPM)

# Coils
COIL_LUBE_PUMP = 0      # Main lube oil pump
COIL_BACKUP_PUMP = 1    # Backup pump
COIL_TRIP = 2           # Trip signal

# Normal values
NORMAL_BEARING_TEMP = 160.0
NORMAL_LUBE_PRESSURE = 30.0
NORMAL_LUBE_TEMP = 120.0
NORMAL_SPEED = 1800.0


class TurbineSimulation:
    def __init__(self):
        self.client = None
        self.bearing1_temp = NORMAL_BEARING_TEMP
        self.bearing2_temp = NORMAL_BEARING_TEMP
        self.lube_pressure = NORMAL_LUBE_PRESSURE
        self.lube_temp = NORMAL_LUBE_TEMP
        self.speed = NORMAL_SPEED
        self.lube_pump = True
        self.backup_pump = False
        self.trip = False

    def connect(self):
        self.client = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT)
        return self.client.connect()

    def write_float(self, address, value):
        builder = BinaryPayloadBuilder(byteorder=Endian.BIG, wordorder=Endian.BIG)
        builder.add_32bit_float(value)
        payload = builder.to_registers()
        self.client.write_registers(address, payload)

    def read_coils(self):
        result = self.client.read_coils(0, 3)
        if result.isError():
            return
        self.lube_pump = result.bits[COIL_LUBE_PUMP]
        self.backup_pump = result.bits[COIL_BACKUP_PUMP]
        self.trip = result.bits[COIL_TRIP]

    def simulate_step(self):
        self.read_coils()

        # Calculate lube oil pressure based on pumps
        if self.lube_pump or self.backup_pump:
            self.lube_pressure = NORMAL_LUBE_PRESSURE + random.uniform(-2, 2)
        else:
            self.lube_pressure = max(0, self.lube_pressure - 2)

        # Bearing temps rise without lubrication
        if self.lube_pressure < 20:
            self.bearing1_temp += 1.0
            self.bearing2_temp += 0.8
        else:
            self.bearing1_temp = max(NORMAL_BEARING_TEMP, self.bearing1_temp - 0.5)
            self.bearing2_temp = max(NORMAL_BEARING_TEMP, self.bearing2_temp - 0.5)

        # Speed affected by trip
        if self.trip:
            self.speed = max(0, self.speed - 50)
        else:
            self.speed = NORMAL_SPEED + random.uniform(-5, 5)

        # Add noise
        self.bearing1_temp += random.uniform(-1, 1)
        self.bearing2_temp += random.uniform(-1, 1)
        self.lube_temp = NORMAL_LUBE_TEMP + random.uniform(-3, 3)

        # Write to registers
        self.write_float(REG_BEARING1_TEMP, self.bearing1_temp)
        self.write_float(REG_BEARING2_TEMP, self.bearing2_temp)
        self.write_float(REG_LUBE_PRESSURE, self.lube_pressure)
        self.write_float(REG_LUBE_TEMP, self.lube_temp)
        self.write_float(REG_TURBINE_SPEED, self.speed)

    def run(self):
        if not self.connect():
            print("Failed to connect to Modbus server")
            return

        print("Turbine Auxiliaries Simulation Started")

        # Initialize
        self.client.write_coil(COIL_LUBE_PUMP, True)
        self.client.write_coil(COIL_BACKUP_PUMP, False)
        self.client.write_coil(COIL_TRIP, False)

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
    sim = TurbineSimulation()
    sim.run()
