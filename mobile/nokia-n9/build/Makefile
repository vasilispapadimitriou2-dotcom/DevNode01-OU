.PHONY: help setup kernel rootfs clean

help:
	@echo "setup   Install Debian/Ubuntu host dependencies (requires sudo)"
	@echo "kernel  Cross-build OMAP kernel and N9 DTB candidate"
	@echo "rootfs  Build minimal Debian ARMHF rootfs (requires sudo)"
	@echo "clean   Remove generated work/ and output/ directories"

setup:
	sudo bash ./scripts/setup-host-debian.sh

kernel:
	bash ./scripts/build-kernel.sh

rootfs:
	sudo bash ./scripts/build-rootfs-debian.sh

clean:
	rm -rf work output
