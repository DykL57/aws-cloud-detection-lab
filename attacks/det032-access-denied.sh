#!/usr/bin/env bash
# DET-032 - Access Denied Burst (T1526)
# Expect >= 5 distinct actions returning AccessDenied / UnauthorizedOperation.
set -u
export AWS_PAGER=""
{
  date -u
  aws cloudtrail describe-trails
  aws iam list-account-aliases
  aws ec2 describe-account-attributes
  aws ec2 describe-instances
  aws ec2 describe-security-groups
  aws accessanalyzer list-analyzers
  aws organizations list-delegated-administrators
  aws resource-explorer-2 list-indexes
  date -u
} 2>&1 | tee det032-attack-output.txt
