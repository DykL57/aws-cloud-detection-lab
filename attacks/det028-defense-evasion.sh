#!/usr/bin/env bash
# DET-028 - attempt to disable CloudTrail logging (T1562.008)
# Expected: AccessDenied, blocked by the SCP. The attempt is still logged.
set -u
export AWS_PAGER=""
aws cloudtrail describe-trails
aws cloudtrail stop-logging --name <TRAIL_NAME>
