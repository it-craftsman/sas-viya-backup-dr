#!/bin/sh
# Copies the SAS Viya backup PVCs and the NFS user data to Azure Blob with restic.
# RESTIC_REPOSITORY, RESTIC_PASSWORD, AZURE_ACCOUNT_NAME and AZURE_ACCOUNT_KEY come from a Secret.
set -eu
: "${BACKUP_HOST:=viya-prod}"
: "${SOURCE_ROOT:=/backup}"
: "${ACCESS_TIER:=Cold}"
R="restic -o azure.access-tier=${ACCESS_TIER}"
# Exit code 10 means "no repository here". Any other error must not trigger an init.
rc=0
$R cat config >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 10 ]; then
  $R init
elif [ "$rc" -ne 0 ]; then
  echo "cannot open repository (exit $rc)" >&2
  exit "$rc"
fi
# A fixed --host keeps the parent snapshot stable across pods with random names.
$R backup --host "$BACKUP_HOST" --tag sas-viya-backup \
  "$SOURCE_ROOT/common" "$SOURCE_ROOT/cas"
$R backup --host "$BACKUP_HOST" --tag user-data "$SOURCE_ROOT/userdata"
$R forget --host "$BACKUP_HOST" --group-by host,tags \
  --keep-daily 14 --keep-weekly 8 --keep-monthly 6
# Prune rewrites pack files. On the cold tier that costs early deletion fees, so only once a month.
if [ "$(date +%d)" = "01" ]; then
  $R prune --max-unused 10%
fi
$R check
