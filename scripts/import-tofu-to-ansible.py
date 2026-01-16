#!/usr/bin/env python3
"""Generate Ansible inventory from OpenTofu state."""

import json
import subprocess
import sys
from pathlib import Path


def get_tofu_output():
    """Get outputs from OpenTofu."""
    try:
        result = subprocess.run(
            ["tofu", "output", "-json"],
            capture_output=True,
            text=True,
            cwd=Path(__file__).parent.parent / "opentofu",
            check=True
        )
        return json.loads(result.stdout)
    except subprocess.CalledProcessError as e:
        print(f"Error running tofu output: {e.stderr}", file=sys.stderr)
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"Error parsing tofu output: {e}", file=sys.stderr)
        sys.exit(1)


def generate_inventory(outputs):
    """Generate Ansible inventory structure from outputs."""
    inventory = {
        "all": {
            "children": {
                "esn_local": {
                    "children": {
                        "hq_domain_controllers": {"hosts": {}},
                        "hq_servers": {"hosts": {}},
                        "hq_workstations": {"hosts": {}},
                        "ir_workstations": {"hosts": {}},
                    }
                },
                "esn_ot_local": {
                    "children": {
                        "sf_domain_controllers": {"hosts": {}},
                        "sf_servers": {"hosts": {}},
                        "sf_workstations": {"hosts": {}},
                        "mr_domain_controllers": {"hosts": {}},
                        "mr_servers": {"hosts": {}},
                        "mr_workstations": {"hosts": {}},
                    }
                },
                "ot_plcs": {"hosts": {}},
                "ot_hmis": {"hosts": {}},
                "defense": {"hosts": {}},
                "redteam": {"hosts": {}},
                "windows": {"children": {"esn_local": {}, "esn_ot_local": {}}},
                "linux": {"children": {"defense": {}, "redteam": {}, "ot_plcs": {}, "ot_hmis": {}}},
            }
        }
    }

    # Process HQ hosts
    hq = outputs.get("hq_hosts", {}).get("value", {})
    for name, info in hq.get("domain_controllers", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["hq_domain_controllers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "dc_role": info["role"],
        }
    for name, info in hq.get("servers", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["hq_servers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }
    for name, info in hq.get("workstations", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["hq_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }
    for name, info in hq.get("ir_workstations", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["ir_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    # Process SF hosts
    sf = outputs.get("sf_hosts", {}).get("value", {})
    for name, info in sf.get("domain_controllers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["sf_domain_controllers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }
    for name, info in sf.get("servers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["sf_servers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }
    for name, info in sf.get("workstations", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["sf_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    # Process MR hosts
    mr = outputs.get("mr_hosts", {}).get("value", {})
    for name, info in mr.get("domain_controllers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["mr_domain_controllers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }
    for name, info in mr.get("servers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["mr_servers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }
    for name, info in mr.get("workstations", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["mr_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    # Process defense hosts
    defense = outputs.get("defense_hosts", {}).get("value", {})
    for name, info in defense.items():
        inventory["all"]["children"]["defense"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "ansible_user": "cyberrange",
            "ansible_connection": "ssh",
        }

    # Process redteam hosts
    redteam = outputs.get("redteam_hosts", {}).get("value", {})
    for name, info in redteam.items():
        inventory["all"]["children"]["redteam"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "ansible_user": "cyberrange",
            "ansible_connection": "ssh",
        }

    # Process OT PLCs
    ot_plcs = outputs.get("ot_plcs", {}).get("value", {})
    for name, info in ot_plcs.items():
        inventory["all"]["children"]["ot_plcs"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "process_type": info.get("process_type", "cooling"),
            "ansible_user": "cyberrange",
            "ansible_connection": "ssh",
        }

    # Process OT HMIs
    ot_hmis = outputs.get("ot_hmis", {}).get("value", {})
    for name, info in ot_hmis.items():
        inventory["all"]["children"]["ot_hmis"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "ansible_user": "cyberrange",
            "ansible_connection": "ssh",
        }

    return inventory


def write_yaml(inventory, output_path):
    """Write inventory as YAML."""
    try:
        import yaml
    except ImportError:
        print("PyYAML not installed. Install with: pip install pyyaml", file=sys.stderr)
        sys.exit(1)

    with open(output_path, 'w') as f:
        f.write("# Auto-generated by import-tofu-to-ansible.py\n")
        f.write("# Regenerate with: python3 scripts/import-tofu-to-ansible.py\n")
        f.write("---\n")
        yaml.dump(inventory, f, default_flow_style=False, sort_keys=False)

    print(f"Inventory written to {output_path}")


def main():
    outputs = get_tofu_output()
    inventory = generate_inventory(outputs)
    output_path = Path(__file__).parent.parent / "ansible" / "inventory" / "hosts.yml"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    write_yaml(inventory, output_path)


if __name__ == "__main__":
    main()
