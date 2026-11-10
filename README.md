# Royal Sword

Private release repository for Royal Sword. Players install the encrypted release and updates with Royal Sword Manager.

The first release will be a0.0.1. Keep editable source, source receipts, and signing material in private local storage. Use the release history here to record versions and their signed delivery catalogs. Store the encrypted binaries as release artifacts or in the distribution bucket.

## Distribution

Sharik prepares an encrypted playable tree with `romfs` and `exefs`, plus a separate signed delivery catalog and content-addressed downloads. Publish those downloads on the public HTTPS host so players can install without a GitHub account. The HTTPS host serves the encrypted files and signed catalogs. The GitHub repositories stay private.

The publisher requires AWS CLI access to the configured distribution bucket. Pass `-EndpointUrl` for a compatible object-storage service. The public HTTPS hostname should be configured separately with support for byte ranges and mutable metadata revalidation.

```powershell
./publish.ps1 -InputDirectory C:/staging/royal-sword-1 -Bucket royal-sword-downloads -Channel Game -WhatIf
```

Omit `-WhatIf` when publishing. Run one publisher at a time. Keep immutable objects, bundles, and signed metadata available across releases. The script uploads the files before replacing the channel pointer. Use `-Channel Manager` with a publication produced by the Manager release tool.
