#!/usr/bin/env bash
# DET-031 - IAM Discovery Burst (T1087.004)
# Expect >= 5 distinct IAM List/Get actions in one 30-min window.
set -u
export AWS_PAGER=""
{
  date -u
  aws sts get-caller-identity
  aws iam list-users
  aws iam list-roles
  aws iam list-groups
  aws iam list-policies --scope Local
  aws iam list-account-aliases
  aws iam get-account-summary
  aws iam get-account-password-policy
  aws iam list-attached-user-policies --user-name stratus-redteam
  date -u
} 2>&1 | tee det031-attack-output.txt
