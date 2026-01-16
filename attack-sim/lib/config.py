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

    def get_ot_targets(self) -> list[dict]:
        """Get list of OT/PLC targets for ICS attacks."""
        ot_targets = []
        for name, ip in self.targets.items():
            if "PLC" in name.upper():
                ot_targets.append({"name": name, "ip": ip})
        return ot_targets
