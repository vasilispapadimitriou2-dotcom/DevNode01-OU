# Nokia N9 — Hardware Bring-up Checklist

Use this file as the test record for each exact RM-696 handset. Mark an item complete only after recording the kernel version, configuration, logs and repeatable test result.

| Subsystem | First proof required | Status |
|---|---|---|
| Boot chain | Identify current firmware, bootloader and recovery mode | Not tested |
| Kernel | Build ARMHF kernel and load N9 device tree | Not tested |
| Early console | Capture kernel/initramfs diagnostics | Not tested |
| eMMC | Detect storage read-only before any write | Not tested |
| Display | Panel lights, stable image, correct 480 × 854 mode | Not tested |
| Orientation | Correct portrait/landscape mapping | Not tested |
| Touch | Multi-touch events and calibrated coordinates | Not tested |
| Buttons | Power and volume keys report correct input events | Not tested |
| USB | Device/host mode and charging negotiation | Not tested |
| Power | Battery state, charger and safe shutdown | Not tested |
| Wi-Fi | Interface, firmware and connect/disconnect | Not tested |
| Bluetooth | Controller, firmware and pairing | Not tested |
| Audio | Speaker, earpiece, microphone and headset routing | Not tested |
| Modem | Modem enumeration, firmware and registration | Not tested |
| Calls/SMS | Incoming/outgoing calls and SMS | Not tested |
| GPS | Fix acquisition and location service | Not tested |
| Sensors | Accelerometer, proximity and ambient light if available | Not tested |
| Camera | Sensor enumeration, capture and flash | Not tested |
| GPU | DRM/SGX status and accelerated rendering | Not tested |
| Thermals | Idle/load temperature and thermal throttling | Not tested |
| Suspend | Suspend, wake, call and alarm behaviour | Not tested |
| Update | Signed update, rollback and power-loss handling | Not tested |

## Test record template

For every test, append:
- Date and device product code.
- Storage variant (16 GB / 64 GB).
- Kernel commit, config hash and device-tree hash.
- Rootfs manifest.
- Command/test procedure.
- Expected result and observed result.
- Relevant logs and photos.
- Data-loss risk and recovery method.
- Tester and pass/fail decision.

## Bring-up order

1. Host-side build and static validation.
2. Emulator/rootfs test.
3. Read-only hardware inventory on the original phone.
4. Recovery backup and verification.
5. Non-destructive boot experiment, if supported.
6. Display, touch, storage, USB and power.
7. Networking and audio.
8. Telephony and modem.
9. Sensors, camera and GPU.
10. Suspend, reliability, updates and rollback.

Do not start by partitioning internal eMMC. A working display is not proof that telephony, power management or safe updates work.
