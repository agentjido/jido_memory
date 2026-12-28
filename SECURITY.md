# Security Policy

## Supported Versions

Jido Memory has one released line, 1.x, and 2.0 is in development. Each
security fix ships as a new release on every affected supported line.

| Release line | Branch | Bug fixes | Security fixes |
| --- | --- | --- | --- |
| 2.0, for Jido v3 (not yet released) | `main` | Before release | Before release |
| 1.x, such as `1.0.1`, for Jido 2.x | `v2.x` | Until 2.0.0 ships | Until 6 months after 2.0.0 ships |
| Releases before 1.0 | None | No | No |

Until 2.0.0 is published, the 1.x line receives bug and security fixes in new
patch releases. After 2.0.0 ships, 1.x receives security fixes only, for 6
months from the 2.0.0 release date. This file will then give the exact end
date. Only the latest 1.x release is patched.

To get a fix, upgrade to the newest release of your line.

Published security advisories identify the affected versions and the version
that contains the fix.

See the list of
[published security advisories](https://github.com/agentjido/jido_memory/security/advisories).

## Report a Vulnerability

Report a suspected vulnerability with
[GitHub private vulnerability reporting](https://github.com/agentjido/jido_memory/security/advisories/new).

Do not report a vulnerability in a public issue, discussion, or pull request.

Include this information when possible:

- A clear description of the vulnerability
- The affected versions and release lines (1.x, the 2.0 development line, or both)
- Reproduction steps or a proof of concept
- The affected files or functions
- The possible confidentiality, integrity, or availability impact
- Known workarounds or a proposed fix
- Whether you shared the information with another party
- Whether you want public credit

Do not include real API keys, access tokens, private prompts, stored memory
records, or user data.

## What to Expect

We aim to acknowledge a report within two business days. We will assess its
scope and severity, keep the reporter informed of important changes, and
develop and test a fix in private.

We use coordinated vulnerability disclosure. We will agree on a public
disclosure date with the reporter and other coordinators. The date can depend
on severity, active exploitation, fix complexity, and downstream risk.

For vulnerabilities in the Hex package, we can coordinate CVE assignment and
publication with the Erlang Ecosystem Foundation CVE Numbering Authority.

We will give public credit when the reporter requests it.

## Research Guidelines

Make a good-faith effort to:

- Avoid privacy violations
- Avoid service disruption or data destruction
- Access only the data that is necessary to demonstrate the vulnerability
- Keep vulnerability details private during the coordinated disclosure

We will not start legal action for good-faith security research that follows
this policy.

This project does not operate a bug bounty program or promise payment for
reports.
