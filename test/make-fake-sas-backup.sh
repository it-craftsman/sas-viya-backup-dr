#!/bin/sh
# Builds a directory tree shaped like the SAS Viya backup PVCs (layout from the SAS docs).
set -eu
ROOT=$1; ID=$2
mkdir -p "$ROOT/common/$ID/__default__/postgres" "$ROOT/common/$ID/__default__/consul" \
         "$ROOT/cas/$ID/__default__/cas-shared-default" "$ROOT/userdata/home/alice"
head -c 3000000 /dev/urandom > "$ROOT/common/$ID/__default__/postgres/SharedServices_pg_dump.dmp"
echo "pg_dump ok" > "$ROOT/common/$ID/__default__/postgres/SharedServices_pg_dump.log"
echo '{"status":"Completed","backupID":"'"$ID"'"}' > "$ROOT/common/$ID/status.json"
head -c 200000 /dev/urandom > "$ROOT/common/$ID/__default__/consul/consul.snap"
head -c 1000000 /dev/urandom > "$ROOT/cas/$ID/__default__/cas-shared-default/caslibs.tar"
echo "proc print data=sashelp.class; run;" > "$ROOT/userdata/home/alice/report.sas"
chown -R 1001:1001 "$ROOT/common" "$ROOT/cas"
chown -R 2001:2001 "$ROOT/userdata"
chmod 0640 "$ROOT/common/$ID/__default__/postgres/SharedServices_pg_dump.dmp"
chmod 0700 "$ROOT/userdata/home/alice"
