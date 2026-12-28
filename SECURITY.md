# Security policy

## Supported versions

Only the latest `v1` release receives fixes.

## Reporting a vulnerability

Do not open a public issue. Report privately through GitHub: **Security**, then
**Report a vulnerability** (<https://github.com/TorvonHQ/scan-action/security/advisories/new>).

If you cannot use GitHub, write to <security@torvon.io>. Email is not encrypted, so send only
what is needed to understand the problem.

Include the Action version or commit, the runner platform, the steps to reproduce and the impact.
Do not include real keys, certificates, tokens or private code. We aim to acknowledge reports
within 5 business days and to keep you informed until a fix is released.

Things we treat as vulnerabilities include: running a CLI download that failed verification,
command injection through inputs, file names or report content, values from a scanned server
reaching the log or the job summary, and exposure of the workflow token.

Vulnerabilities in the scanner itself belong to
[TorvonHQ/torvon](https://github.com/TorvonHQ/torvon/security/policy).
