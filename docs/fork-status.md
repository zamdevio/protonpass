# Fork status and release notices

> **Skim:** How a release build learns about a newer release or an urgent security notice, what `fork-status.json` may contain, and what happens when GitHub is missing or unreachable. The hyphen in this file name matches the fetched file `fork-status.json`.

The live file is [`fork-status.json`](../fork-status.json) on `main`. A release build reads it from the GitHub contents API. The current file is only `{ "version": 1 }`, so no security flag is active. Settings → Releases shows check times in the browser's local timezone.

## Change guard

The `fork-status` workflow runs [`scripts/forkstatus.sh`](../scripts/forkstatus.sh) on every push and pull request. The check fails when the proposed file is invalid, or when the change newly makes the latest published fork release require an update, unless the same change adds or updates `fork-status.ack`.

```
blockAtOrBelow=fork-1.45.0
severity=high
reason=Published builds through fork-1.45.0 need the fixed release.
```

`blockAtOrBelow` and `severity` must match the new status file. The reason must be non-empty. A later lockout needs a new acknowledgement. Clearing a flag, changing only the message or link, lowering severity, and a high or critical threshold that stays below the latest published release pass without an acknowledgement. If GitHub has no published release, the check uses the newest `fork-*` tag. If that lookup fails while the change could lock a release, the check fails.

The workflow reports the result. `main` has to require the `fork-status` check before a direct push is blocked. This repository does not turn that protection on by itself.

## Release tags

| Kind | Tag | Meaning |
| --- | --- | --- |
| Stable | `fork-<upstream>` | The promoted release for that Proton Pass version. |
| Development | `fork-<upstream>-rN` | A working release while that upstream version is still being developed. |
| Local | `fork-dev` | Not a release. Update and security notices do not apply. |

`<upstream>` is the Proton Pass version, such as `1.45.0`. `N` is the development release number. The tag baked into a build is the value in [`config/release.conf`](../config/release.conf). A stable tag sorts after every `-rN` tag of the same upstream version. Older development tags of that upstream stay valid so an existing build can still be compared and flagged.

## Two checks

Both checks run at most once a day, when the popup or settings page opens. **Check now** on Settings → Releases forces a fresh check.

| Check | Default | Can the user turn it off? | Request |
| --- | --- | --- | --- |
| Security notice | On for a release build | No | `GET /repos/zamdevio/protonpass/contents/fork-status.json` |
| Ordinary update notice | On | Yes, Settings → Releases | `GET /repos/zamdevio/protonpass/releases/latest` |

The ordinary check never downloads or installs anything. It only shows a notice when the latest published release is newer than the installed tag. A development `-rN` tag is not treated as the latest release unless GitHub marks it as the latest full release. Publish development builds as prereleases if the ordinary notice should point only at the stable tag.

A release build still fetches the security file when ordinary update notices are off.

## Status file

Unknown keys, wrong types, oversized text, a non-fork link, or an invalid tag reject the whole file.

```json
{
  "version": 1,
  "releaseTag": "fork-<upstream>",
  "security": {
    "blockAtOrBelow": "fork-<upstream>-rN",
    "severity": "high",
    "action": "require-update",
    "message": "This build is withdrawn. Install the fixed release.",
    "url": "https://github.com/zamdevio/protonpass/releases/tag/fork-<upstream>"
  },
  "sunset": {
    "message": "Upstream Proton Pass now includes account switching.",
    "upstreamUrl": "https://github.com/ProtonMail/WebClients/releases/tag/proton-pass@<upstream>"
  }
}
```

| Field | Rule |
| --- | --- |
| `version` | Must be `1`. |
| `releaseTag` | Optional. `fork-dev`, a stable tag, or a development tag. |
| `security.blockAtOrBelow` | Optional stable or development tag. Builds at or below it are flagged. |
| `security.severity` | `low`, `medium`, `high`, or `critical`. A threshold with no severity is `medium`. |
| `security.action` | Must match the severity: `notice`, `banner`, or `require-update`. |
| `security.message` | Optional text, 500 characters at most. |
| `security.url` | Optional `https` link into `github.com/zamdevio/protonpass`. |
| `sunset` | Optional message and upstream link. |

| Severity | Notice | Vault |
| --- | --- | --- |
| `low` | One dismissible banner across the popup and settings | Available |
| `medium` | One banner that stays visible | Available |
| `high` | One banner that stays visible. Search, the item list, and the vault sidebar stay hidden | Blocked until the installed tag is newer than `blockAtOrBelow` |
| `critical` | One banner that says the build is compromised. Search, the item list, and the vault sidebar stay hidden | Blocked the same way |

Until an offline public key is baked into the build, an unsigned file cannot raise `high` or `critical`. When the key exists, the build also fetches `fork-status.json.sig` and accepts the file only with a valid signature.

## When GitHub does not answer

| Result | Security check | Ordinary update check |
| --- | --- | --- |
| Latest release returns 404 | Not used | Treated as no published release. The last known release stays. No error is shown. |
| Status file returns 404 | Keeps the last accepted flag and tries again on the next open | Not used |
| Network unreachable | Keeps the last accepted flag and tries again on the next open | Keeps the last known release and shows that GitHub is unreachable |
| Other HTTP error or invalid JSON | Keeps the last accepted flag | Records the error on the Releases page |
| Invalid or unsigned high/critical file | Rejects the new file and keeps the last accepted flag | Not used |

A compromised build can ignore its own checker. The GitHub advisory remains the reliable channel.

## Related

- [`security.md`](./security.md)
- [`../SECURITY.md`](../SECURITY.md)
- [`../maintainer/systems/advisory.md`](../maintainer/systems/advisory.md)
