# Security policy

## Supported versions

The project is pre-1.0 and maintained on a best-effort basis. Security fixes target the latest published release and active development branch. Older versions are not guaranteed patches.

## Reporting a vulnerability

Please avoid public issues containing exploit details, private code, credentials, or personal information. Use the repository's Security tab and private vulnerability reporting if available. If unavailable, contact the maintainer privately using the Discord profile linked on [the maintainer's GitHub profile](https://github.com/Atif9988). Send a concise description, affected version, reproduction steps and impact. Do not test against other people's production systems or send live secrets.

The maintainer will review reports as availability permits and coordinate disclosure after a fix where practical. There is no guaranteed response time or bounty program.

## Security boundaries

These libraries are building blocks, not a complete security system. Validate untrusted inputs on the server, use server-owned authorization and resource data, and use trusted rate-limiter keys. Never use the examples as a substitute for access control or secure persistence.
