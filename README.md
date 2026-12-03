# SAS Viya 4 on AKS: off-cluster backups with restic

Companion code for the article "Your In-Cluster Backups Die With AKS. Here's How I Keep SAS Viya Recoverable". The Medium article link will be added here after the article is published.

- `terraform/main.tf`: storage account for the off-cluster copy (cold tier, ZRS, blob and container soft delete, network rules, CanNotDelete lock). Validated, not applied.
- `k8s/`: CronJob that mounts `sas-common-backup-data`, `sas-cas-backup-data` and the NFS user data PVC read-only and runs restic, restore Job (mounts the same three claims, user data writable), kustomization, and `secret.example.yaml`.
- `k8s/scripts/backup.sh`, `k8s/scripts/restore-from-blob.sh`: the scripts the pods run.
- `test/`: Azurite-based tests (local and in a single-node k3s cluster).

Never commit real values for RESTIC_PASSWORD or AZURE_ACCOUNT_KEY. Keep the restic password outside the cluster too, or the backups die with it.

The kustomization does not apply the Secret. Create `viya-offsite-backup` in the SAS Viya namespace before you apply the CronJob or the restore Job. Use `k8s/secret.example.yaml` as a template after replacing every `change-me`, or create it with Sealed Secrets or the External Secrets Operator:

```
kubectl create secret generic viya-offsite-backup -n viya \
  --from-literal=RESTIC_REPOSITORY='azure:restic-viya:/' \
  --from-literal=RESTIC_PASSWORD='change-me' \
  --from-literal=AZURE_ACCOUNT_NAME='change-me' \
  --from-literal=AZURE_ACCOUNT_KEY='change-me'
```

`restore-from-blob.sh` takes the SAS backup ID as the first argument and an optional restic snapshot ID as the second. The snapshot ID also comes from the `SNAPSHOT_ID` environment variable and defaults to `latest`. Set `RESTORE_USER_DATA=true` only when the NFS share itself is gone, and `USER_DATA_SNAPSHOT_ID` if you need a user data snapshot other than `latest` (the user data snapshot is separate from the SAS backup snapshot, so it has its own variable); the restore Job already mounts that claim.

## What was tested (2 December 2026)

- Terraform 1.17.1, hashicorp/azurerm 5.15.0: `terraform fmt -check` and `terraform validate` pass. No plan or apply (no Azure credentials).
- kustomize 5.8.3 build plus kubeconform 0.8.0 (`-strict`, Kubernetes 1.34.0): the ConfigMap, the CronJob and the separately applied restore Job are valid. The placeholder Secret is not part of the kustomization.
- restic 0.20.0 against Azurite (Blob, TLS, production-style host name): init, two backups, forget, monthly prune path, check, restore of one backup ID with owner, mode and mtime preserved, checksums identical. All blobs written in the Cold tier.
- k3s v1.34.2: the CronJob ran twice as real Jobs with `readOnlyRootFilesystem`, the second run used the first snapshot as parent. Namespace and volumes deleted, empty volumes recreated, restore Job restored the backup ID byte for byte.

## Start Azurite for the tests

Install restic 0.20.0 on your PATH, or place the binary in `tools/` at the repo root. Generate a local TLS certificate first. The private keys are not in the repository:

```
cd test
./certs/generate-certs.sh
npm install azurite @azure/storage-blob
./node_modules/.bin/azurite-blob --blobHost 0.0.0.0 --blobPort 10443 --location azurite \
  --cert certs/tls.crt --key certs/tls.key --skipApiVersionCheck --loose
```

Add `127.0.0.1 devstoreaccount1.blob.azurite.test` to `/etc/hosts`, then run `./run-local-test.sh`. `test/env.sh` resolves certificate and tool paths from the `test/` directory, so a clone does not depend on a fixed `/workspace` path.

The k3s overlay in `test/k8s-e2e/pvs.yaml` still uses hostPath `/workspace/sas-viya-backup-dr/test/e2e/src`. Adjust those paths if you run that overlay from a clone.
