# Attack simulation

All attacks were run manually with the AWS CLI from Kali Linux, using a dedicated
IAM user with AdministratorAccess (removed at the end of the sprint).

```bash
export AWS_PROFILE=stratus AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
```

Each script is read-only except the persistence script, which creates and then
leaves an IAM user/key for the defender to clean up.
