#!/usr/bin/env python3
"""
Cooling Water System Simulation for OpenPLC
Simulates primary cooling loop for turbine condenser.
"""

import time
import random
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadBuilder

# Modbus server (OpenPLC)
MODBUS_HOST = "127.0.0.1"
MODBUS_PORT = 502

# Register map
# Holding Registers (read/write)
REG_INLET_TEMP = 0      # Inlet temperature (F) - 2 registers for float
REG_OUTLET_TEMP = 2     # Outlet temperature (F)
REG_FLOW_RATE = 4       # Flow rate (GPM)
REG_PUMP1_SPEED = 6     # Pump 1 speed (%)
REG_PUMP2_SPEED = 8     # Pump 2 speed (%)

# Coils (discrete outputs)
COIL_PUMP1_RUN = 0      # Pump 1 running
COIL_PUMP2_RUN = 1      # Pump 2 running
COIL_INLET_VALVE = 2    # Inlet valve open
COIL_OUTLET_VALVE = 3   # Outlet valve open

# Process parameters
NORMAL_INLET_TEMP = 65.0
NORMAL_OUTLET_TEMP = 95.0
NORMAL_FLOW_RATE = 10000.0
MAX_TEMP = 150.0


class CoolingSimulation:
    def __init__(self):
        self.client = None
        self.inlet_temp = NORMAL_INLET_TEMP
        self.outlet_temp = NORMAL_OUTLET_TEMP
        self.flow_rate = NORMAL_FLOW_RATE
        self.pump1_speed = 75.0
        self.pump2_speed = 0.0
        self.pump1_running = True
        self.pump2_running = False
        self.inlet_valve = True
        self.outlet_valve = True

    def connect(self):
        self.client = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT)
        return self.client.connect()

    def write_float(self, address, value):
        builder = BinaryPayloadBuilder(byteorder=Endian.BIG, wordorder=Endian.BIG)
        builder.add_32bit_float(value)
        payload = builder.to_registers()
        self.client.write_registers(address, payload)

    def read_coils(self):
        result = self.client.read_coils(0, 4)
        if result.isError():
            return
        self.pump1_running = result.bits[COIL_PUMP1_RUN]
        self.pump2_running = result.bits[COIL_PUMP2_RUN]
        self.inlet_valve = result.bits[COIL_INLET_VALVE]
        self.outlet_valve = result.bits[COIL_OUTLET_VALVE]

    def simulate_step(self):
        # Read current coil states (commands from HMI)
        self.read_coils()

        # Calculate flow based on pump and valve states
        total_pump = 0.0
        if self.pump1_running:
            total_pump += self.pump1_speed
        if self.pump2_running:
            total_pump += self.pump2_speed

        valve_factor = 1.0
        if not self.inlet_valve or not self.outlet_valve:
            valve_factor = 0.1  # Severely restricted flow

        self.flow_rate = (total_pump / 100.0) * NORMAL_FLOW_RATE * valve_factor

        # Temperature rises if flow is reduced
        if self.flow_rate < NORMAL_FLOW_RATE * 0.5:
            self.outlet_temp += 0.5  # Temperature rising
        else:
            # Return to normal
            self.outlet_temp = max(NORMAL_OUTLET_TEMP, self.outlet_temp - 0.2)

        # Add some noise
        self.inlet_temp = NORMAL_INLET_TEMP + random.uniform(-2, 2)
        self.outlet_temp = min(MAX_TEMP, self.outlet_temp + random.uniform(-1, 1))
        self.flow_rate += random.uniform(-100, 100)

        # Write values to Modbus registers
        self.write_float(REG_INLET_TEMP, self.inlet_temp)
        self.write_float(REG_OUTLET_TEMP, self.outlet_temp)
        self.write_float(REG_FLOW_RATE, self.flow_rate)
        self.write_float(REG_PUMP1_SPEED, self.pump1_speed if self.pump1_running else 0)
        self.write_float(REG_PUMP2_SPEED, self.pump2_speed if self.pump2_running else 0)

    def run(self):
        if not self.connect():
            print("Failed to connect to Modbus server")
            return

        print("Cooling Water Simulation Started")
        print(f"Modbus: {MODBUS_HOST}:{MODBUS_PORT}")

        # Initialize coils to safe state
        self.client.write_coil(COIL_PUMP1_RUN, True)
        self.client.write_coil(COIL_PUMP2_RUN, False)
        self.client.write_coil(COIL_INLET_VALVE, True)
        self.client.write_coil(COIL_OUTLET_VALVE, True)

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
    sim = CoolingSimulation()
    sim.run()
