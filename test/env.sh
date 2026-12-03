# Azurite's published development account. Not a real secret.
# https://learn.microsoft.com/en-us/azure/storage/common/storage-use-azurite
# Source this file from a script in test/, or after `cd` into test/.
_TEST_DIR=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)
export AZURE_ACCOUNT_NAME=devstoreaccount1
export AZURE_ACCOUNT_KEY='Eby8vdM02xNOcqFlqUwJPLlmEtlCDXJ1OUzFT50uSRZ6IFsuFq2UVErCz4I6tq/K1SZFPTOtr/KBHBeksoGMGw=='
export AZURE_ENDPOINT_SUFFIX=azurite.test:10443
export SSL_CERT_FILE="$_TEST_DIR/certs/ca.crt"
export RESTIC_REPOSITORY=azure:restic-viya:/
export RESTIC_PASSWORD=change-me-test-only
export RESTIC_CACHE_DIR=/tmp/restic-cache-viya-test
# Optional local binaries. Otherwise install restic (and friends) on PATH.
export PATH="$_TEST_DIR/../tools:$PATH"
