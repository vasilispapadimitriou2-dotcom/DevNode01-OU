# Public Release Procedure — DevNode01 PC Live alpha.6

The private `ChonOS` repository remains private. The public binary release is
published to `vasilispapadimitriou2-dotcom/DevNode01-OU` only after a successful
private build and a human compliance review.

1. Run the `DevNode01 UEFI USB Image` workflow on the release-candidate branch.
2. Review the build artifact: SPDX SBOM, package/source index, source bundle,
   Debian copyright archives, notices, image checksum and QEMU smoke-test log.
3. Create a fine-grained GitHub token restricted to public `DevNode01-OU` with
   **Contents: Read and write**, then add it to private `ChonOS` as the
   `DEVNODE01_RELEASE_TOKEN` Actions secret.
4. Configure the `public-release` GitHub Actions environment with required
   reviewers where supported.
5. Run `Publish DevNode01 public release` manually with the successful build run
   ID and tag. Set `distribution_approved` to true only after review.

The workflow checks image/source checksums, SPDX, source index and notices before
creating/updating the public pre-release. It does not perform legal review.

Build #112 / alpha.5 remains unchanged and private. Alpha.6 excludes Debian
contrib, non-free and non-free-firmware; some hardware may need independently
obtained vendor firmware. The generated SBOM is an automated inventory, not a
legal certification.
