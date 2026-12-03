#!/bin/sh
# Runs after a fresh SAS Viya install, in a pod that mounts the new, empty
# backup PVCs sas-common-backup-data and sas-cas-backup-data at SOURCE_ROOT.
# It also mounts the NFS user data claim at SOURCE_ROOT/userdata, used only
# when RESTORE_USER_DATA=true.
# The SAS restore job can run only after this script has written the backup
# ID onto those claims.
# Usage: restore-from-blob.sh list
#        restore-from-blob.sh <backup-id> [snapshot-id]
# snapshot-id defaults to $SNAPSHOT_ID, or latest.
# The user data snapshot is a different snapshot in the repository, so it has
# its own variable, USER_DATA_SNAPSHOT_ID, which also defaults to latest.
set -eu
: "${BACKUP_HOST:=viya-prod}"
: "${SOURCE_ROOT:=/backup}"
R="restic -o azure.access-tier=${ACCESS_TIER:-Cold}"
SNAP="${SNAPSHOT_ID:-latest}"
if [ "${1:-list}" = "list" ]; then
  $R snapshots --host "$BACKUP_HOST" --tag sas-viya-backup
  $R ls "$SNAP" --host "$BACKUP_HOST" --tag sas-viya-backup "$SOURCE_ROOT/common"
  exit 0
fi
ID=$1
if [ -n "${2:-}" ]; then
  SNAP=$2
fi
$R dump "$SNAP" --host "$BACKUP_HOST" --tag sas-viya-backup "$SOURCE_ROOT/common/$ID/status.json"
# Writes the backup ID onto the new PVCs, sas-common-backup-data and
# sas-cas-backup-data, with owner, mode and timestamps as SAS requires.
$R restore "$SNAP" --host "$BACKUP_HOST" --tag sas-viya-backup --target / \
  --include "$SOURCE_ROOT/common/$ID" --include "$SOURCE_ROOT/cas/$ID"
# The NFS user data usually survives a lost cluster. Restore it only when the share itself is gone.
if [ "${RESTORE_USER_DATA:-false}" = "true" ]; then
  $R restore "${USER_DATA_SNAPSHOT_ID:-latest}" --host "$BACKUP_HOST" --tag user-data --target /
fi
