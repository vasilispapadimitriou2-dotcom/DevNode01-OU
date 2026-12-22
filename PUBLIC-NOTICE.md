# DevNode01 OS Cloud Workspaces Client — Public Use and Safety Notice

**Creator:** DevNode01 OÜ  
**Product:** DevNode01 OS Cloud Workspaces Client 0.1.0-alpha.9  
**Status:** Engineering pre-release, not production-certified.

This is a non-installable x86_64 Live USB client for the separately hosted Kasm Workspaces service at https://devnode01.papadimitriou.pro. It does not host Kasm, local AI models, Athena inference, credentials or user workspaces. Athena is intended to run only inside a separately managed Kasm Workspace.

The image targets 64-bit UEFI removable-media boot and uses a read-only SquashFS root with a RAM-backed session overlay. Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot without a signed loader are outside the verified scope. QEMU success does not establish physical-PC compatibility or production readiness.

Writing the raw IMG overwrites the selected USB target. Verify the device by model and capacity and never choose the host's internal SSD. The product has no installer or intended internal-disk partitioning path.

Third-party binaries and vendor firmware remain subject to their own licences and redistribution conditions. Read [Third-Party Notices](cloud-workspaces-client/THIRD_PARTY_NOTICES.md) and retain the generated SBOM, package, firmware and copyright records with each matching release artifact.

The image is provided AS IS to the maximum extent permitted by law. Do not rely on it for production data, critical services, regulated or safety-sensitive workloads. This notice is not a final EULA, warranty, legal clearance certificate or support agreement.
