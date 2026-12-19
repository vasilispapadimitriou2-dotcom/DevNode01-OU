# Privacy Statement — DevNode01 PC Live alpha.5

**Creator:** DevNode01 OÜ  
**Scope:** DevNode01 PC Live 0.1.0-alpha.5 / Build #112

## Local operation

This edition is designed around local execution. Athena sends prompts to the bundled local inference runtime; this release does not require an OpenAI API key or a remote inference endpoint. The desktop gateway, Athena bridge and model server are documented as loopback services.

The System screen can display local device telemetry. The architecture documentation states that this telemetry is displayed locally and is not sent to Athena or a cloud endpoint in this release.

## Network access

Network access may be used for ordinary connectivity and for the Software Center to retrieve public source repositories from GitHub. Source compilation is designed to occur in a network-isolated build environment. The presence of network access for these functions means this product should not be described as completely offline in every workflow.

## Live session storage

The Live root uses a RAM-backed session overlay. Source checkouts, build outputs and session-installed applications are intended to be temporary and removed at reboot. Do not treat the Live session as persistent storage.

## Data minimisation and user responsibility

Do not enter passwords, API keys, personal data, confidential business information or regulated data into the alpha interface. Do not upload sensitive diagnostic logs to public issues. Review public source projects and their licences before using the Software Center.

## Limitations

This is a preliminary product-specific statement, not a completed independent privacy audit or a promise that every dependency is free of telemetry. Third-party components may have their own network behaviour and privacy terms. Production deployment requires a component-level network and privacy review.

For privacy questions, contact DevNode01 OÜ through the contact details published on its official website or the repository owner's verified GitHub profile.