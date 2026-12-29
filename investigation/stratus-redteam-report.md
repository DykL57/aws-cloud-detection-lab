# Investigation Report — stratus-redteam Simulated Compromise

- **Analyst:** Daniel Luchter
- **Investigation date:** 2026-12-29
- **Data source:** index=aws, sourcetype=aws:cloudtrail (CloudTrail via the Splunk Add-on for AWS)
- **Subject:** IAM user stratus-redteam (simulated attacker, AdministratorAccess)
- **Activity window:** 2026-12-26 to 2026-12-28
- **Origin:** a single external egress IP (masked), AWS CLI on Kali Linux, region us-east-1

## Executive summary
A simulated attacker operating as the IAM user stratus-redteam performed account
discovery, reconnaissance against logging, S3 enumeration, established persistence
by creating a new IAM user with an access key, and attempted to disable CloudTrail.
The log-tampering attempt and several enumeration calls were blocked by a Service
Control Policy (SCP), but the attempts were still recorded. All phases map to
existing detections (DET-028 to DET-032). Live firing was confirmed for DET-031
and DET-032 during controlled runs on 2026-12-28; the persistence user created on
2026-12-26 was later removed during cleanup.

## Timeline — 2026-12-26 (simulated intrusion)
| Time | Action | Result | Phase / ATT&CK |
|---|---|---|---|
| 13:22 | GetCallerIdentity (STS) | success | Discovery — whoami |
| 13:27-14:14 | DescribeAccountAttributes (EC2), many | FAILED UnauthorizedOperation | Stratus Red Team pre-flight, blocked by SCP |
| 14:09 | DescribeRegions (EC2) | success | Discovery — region enumeration |
| 14:21 | LookupEvents (CloudTrail) | success | Discovery — read recent CloudTrail history |
| 14:21-14:23 | DescribeTrails (CloudTrail) | FAILED AccessDenied | Defense Evasion recon — T1562.008 |
| 14:23 | ListBuckets (S3) | success | Discovery — S3 enumeration |
| 15:34 | CreateUser + AttachUserPolicy + CreateAccessKey | success | Persistence — new admin user + key (T1136.003, T1098.001) |
| 15:51 | CreateUser (repeat) | FAILED EntityAlreadyExists; policy + key re-created | Persistence — second key |
| 16:13 | StopLogging (CloudTrail) | FAILED AccessDenied | Defense Evasion — attempted log tampering (T1562.008) |

## Timeline — 2026-12-28 (cleanup and controlled detection runs)
| Time | Action | Result | Note |
|---|---|---|---|
| 15:09-15:15 | ListAccessKeys, DeleteAccessKey x2, DetachUserPolicy, DeleteUser | success | Teardown of the persistence user |
| 16:57 and 17:13 | 8 distinct IAM List/Get actions per run | mixed | IAM discovery burst x2 -> DET-031 |
| 17:38 | 8 distinct actions returning AccessDenied / UnauthorizedOperation | all denied | Access-denied burst -> DET-032 |

## Detection coverage
| Phase | ATT&CK | Rule | Status |
|---|---|---|---|
| Account / IAM discovery | T1087.004 | DET-031 | Confirmed firing (12-28) |
| Permission probing | T1526 | DET-032 | Confirmed firing (12-28) |
| Attempted log tampering | T1562.008 | DET-028 | Attempt recorded; rule alerts on the attempt |
| New admin IAM user | T1136.003 | DET-029 | Matches 12-26 activity |
| Access key for another user | T1098.001 | DET-030 | Matches 12-26 activity |

DET-028, DET-029 and DET-030 were authored after the 12-26 activity, so this report
documents the activity they are designed to catch rather than a live alert from that
date. DET-031 and DET-032 were validated with live, scheduled alerts.

## Observations
- Granular SCP: LookupEvents (read CloudTrail history) succeeded, while DescribeTrails
  and StopLogging (manage the trail) were denied. The attacker could read recent
  events but could not enumerate or disable logging.
- S3 enumeration succeeded: as Admin, the attacker could ListBuckets and would see
  the CloudTrail log bucket name. The ingestion identity is least-privilege, but an
  account-level Admin is not constrained by it.
- Data-quality note: in the 12-26 window each event is delivered twice in CloudTrail.
  Because the detections count distinct actions with dc(eventName), the duplication
  does not inflate thresholds. A separate ingestion review is still worthwhile.

## Recommendations
- Alert on a single IAM identity operating from more than one source IP (the v2
  throttling change moves toward this).
- Keep the SCP that blocks StopLogging / DeleteTrail; it prevented the only
  destructive step in this scenario.
- Review the CloudTrail duplicate-delivery issue at the ingestion layer.
