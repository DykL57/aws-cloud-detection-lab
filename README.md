# AWS Cloud Detection Lab

Detection engineering for AWS CloudTrail in Splunk, built with a purple-team method: simulate an attack, detect it, tune the rule against a real baseline, and document honestly. Every detection is mapped to MITRE ATT&CK and validated end to end against simulated activity.

## MITRE ATT&CK coverage

| ID | Detection | Tactic | Technique |
|----|-----------|--------|-----------|
| DET-028 | CloudTrail Logging Disabled / Attempted | Defense Evasion | T1562.008 |
| DET-029 | New IAM User With AdministratorAccess | Persistence | T1136.003 |
| DET-030 | Access Key Created For Another User | Persistence | T1098.001 |
| DET-031 | IAM Discovery Burst | Discovery | T1087.004 |
| DET-032 | Access Denied Burst | Discovery | T1526 |
| DET-034 | First-Seen Cross-Service Discovery (UEBA) | Discovery | T1526 |

## Ingestion pipeline

```
CloudTrail trail --> S3 bucket --> Splunk Add-on for AWS (Generic S3 input)
                                   sourcetype = aws:cloudtrail
                                   index = aws  (on the indexer, IDX01)
```

Logs are pulled by a least-privilege IAM user (`splunk-ingest`) with read-only access to the CloudTrail log bucket.

## Environment constraints (and how they shaped the rules)

Running on a free-tier AWS account made the lab more realistic, not less:

- **No GuardDuty** (needs an account upgrade), so this is a log-driven, detection-only lab.
- **A Service Control Policy blocks CloudTrail management actions** (`StopLogging`, `DeleteTrail`) even for Admin. Tampering can only be *attempted*, so the rules detect the attempt.
- **The AWS Add-on sets `errorCode="success"` on successful events**, so the rules match `errorCode="success"` rather than `NOT errorCode=*`.
- **CloudTrail delivery lags 10-15 minutes**, so scheduled alerts search by index time (`_index_earliest` / `_index_latest`) over a 24h event window and do not miss delayed events.

## Detection design principles

- **Group by what the attacker does not change, count what they do change.** DET-031 and DET-032 group by identity and count distinct API actions with `dc()`.
- **A threshold alone is not enough.** In the DET-031 baseline, legitimate browser activity reached 19 distinct IAM actions in 30 minutes — more than the simulated attack. Browser and console user agents are excluded.
- **Throttle on the fields whose change an analyst must see.** DET-028 throttles on `actor_arn, actions, outcome`, so a success following a blocked attempt raises a new alert instead of being suppressed.
- **Counting distinct actions is robust to duplicate log delivery.** When CloudTrail delivered each event twice, `dc()`-based thresholds were unaffected.

## Validation

- **DET-031** — 30-day baseline of 441 IAM List/Get events; only the simulated attacker crossed the threshold. End-to-end detection latency about 17 minutes.
- **DET-032** — baseline showed legitimate identities reached at most 3 distinct denied actions per 30 minutes, so the threshold is 5. A 30-day backtest flagged only the simulated attacker.

## Limitations

- `userAgent` is attacker-controlled and spoofable; discovery through the AWS console is not detected.
- The baseline comes from a single-admin lab; a production environment needs allowlists for IaC, CSPM and inventory tooling.
- Low-and-slow probing spread over hours stays below the threshold.
- The v2 multi-IP evasion logic (group by identity only) is designed but not yet attack-tested.

## Repository layout

```
aws-cloud-detection-lab/
├── README.md              # this file
├── detections/            # DET-028 ... DET-032, one markdown per rule
├── spl/                   # the SPL search for each detection
├── attacks/               # AWS CLI commands used to simulate each attack
├── screenshots/           # alert configs and triggered-alert evidence
└── investigation/         # stratus-redteam incident report
```

## Attack simulation

Attacks were run manually with the AWS CLI from Kali Linux (Stratus Red Team was evaluated first but failed its pre-flight check, blocked by the SCP). The simulated attacker was a dedicated IAM user with AdministratorAccess, removed at the end of the sprint. The full activity timeline and kill-chain mapping are in [`investigation/`](investigation/).

## Author

**Daniel Luchter** — SOC / SIEM / Detection Engineering
[LinkedIn](https://linkedin.com/in/danielluchter) · [GitHub](https://github.com/DykL57)
