# SCRAM

Security Cyber Range for Active-directory Mastery

SCRAM is a purple team training environment for incident response, logging, and offensive security training. It emulates Empire State Nuclear (ESN), a fictional nuclear power company with corporate headquarters in Albany and two operational technology sites.

The environment consists of two Active Directory forests with bidirectional trust, intentional vulnerabilities for offensive training, and a defense stack including Wazuh SIEM and Velociraptor EDR.

Infrastructure is deployed with OpenTofu and configured with Ansible. The ref/GOAD submodule contains the Orange Cyberdefense GOAD project used as a reference for Ansible patterns.

This project is under active development.
