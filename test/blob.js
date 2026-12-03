// Small helper for the Azurite test: create the container (Terraform does this in Azure)
// and report the access tier of every blob restic wrote.
const { BlobServiceClient, StorageSharedKeyCredential } = require("@azure/storage-blob");
const acct = process.env.AZURE_ACCOUNT_NAME, key = process.env.AZURE_ACCOUNT_KEY;
const url = `https://${acct}.blob.${process.env.AZURE_ENDPOINT_SUFFIX}`;
const svc = new BlobServiceClient(url, new StorageSharedKeyCredential(acct, key));
const c = svc.getContainerClient("restic-viya");
(async () => {
  const cmd = process.argv[2];
  if (cmd === "create") { await c.createIfNotExists(); console.log("container ready"); }
  if (cmd === "tiers") {
    const count = {};
    for await (const b of c.listBlobsFlat()) {
      const k = `${b.name.split("/")[0]}:${b.properties.accessTier}`;
      count[k] = (count[k] || 0) + 1;
    }
    console.log(JSON.stringify(count));
  }
})().catch(e => { console.error(e.message); process.exit(1); });
