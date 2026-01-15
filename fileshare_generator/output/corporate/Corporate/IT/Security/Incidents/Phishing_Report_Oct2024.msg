From: security@esn.local
To: ciso@esn.local
Subject: INCIDENT: Phishing Campaign Oct 2024
Date: Wed, 16 Oct 2024 00:00:00 -0500
MIME-Version: 1.0
Content-Type: text/plain; charset=utf-8

On October 15, 2024, ESN received a coordinated phishing campaign targeting employees in the IT and Finance departments.

CAMPAIGN DETAILS:
Campaign ID: ESN-PHI-2024-10-001
First Detection: 2024-10-15 09:30 UTC
Duration: 4 hours (contained by email filters)
Affected Users: 47 employees received emails

ATTACK CHARACTERISTICS:
Subject: "Urgent: Please verify your credentials - Security Update Required"
Sender Spoofing: From field shows "security@esn.local" (actual sender: attacker.tld)
Attack Vector: Credential harvesting form hosted at fake-esn-security.ru
Delivery Method: Email with embedded link

AFFECTED ACCOUNTS:
rmartinez@esn.local - Clicked link, did NOT enter credentials
bjones@esn.local - Clicked link, DID enter credentials (COMPROMISED)
ksmith@esn.local - Did not click
[44 others listed in incident tracker]

INDICATORS OF COMPROMISE (IOCs):
• Malicious Domain: fake-esn-security.ru (208.91.113.45)
• Email Hash: 5d41402abc4b2a76b9719d911017c592
• Attachment Hash: None (link-based only)

ACTIONS TAKEN:
1. Email filters updated to block sender domain
2. Malicious URL added to firewall block list
3. Compromised account (bjones) password reset
4. Notification sent to DFIR team for forensic analysis
5. Additional monitoring enabled on Finance department

RECOMMENDATIONS:
1. Conduct phishing awareness training (mandatory)
2. Implement DMARC/SPF stricter controls
3. Deploy push-based MFA (no SMS or email codes)
4. Monitor for lateral movement from compromised accounts

Status: CLOSED - No evidence of successful intrusion beyond credential capture.
Investigated by: Robert Martinez, Security Team
Date: October 15-16, 2024