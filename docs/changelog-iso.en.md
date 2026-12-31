# Ubuntu Sky1 ISOs for the Orange Pi 6 Plus: what's new

🇫🇷 [Français](changelog-iso.md) | 🇬🇧 English

Unofficial ISOs, built by BOOKWORM from the official Ubuntu ISOs.
Project, documentation and sources: https://github.com/lpennisi73-tech/OPI6PLUS-UBUNTU

## Version 20261231 (recommended)

| ISO | Ubuntu | SHA256 |
|---|---|---|
| `ubuntu-26.10-bookworm-sky1-orangepi6plus-arm64-20261231.iso` | 26.10 | `cc2861243be2119aeefc5baa6d43f26b562863b227dc3ef132426b3b39e12bdb` |
| `ubuntu-26.04.1-bookworm-sky1-orangepi6plus-arm64-20261231.iso` | 26.04.1 LTS | `7f017ff44b393ec017028356c6b66b7f2d401cbe6d7454da3c9644ae66e917d4` |

| Component | Before (20261112) | Now |
|---|---|---|
| Kernel | Linux 7.3.1 (7.3.1-2) | **Linux 7.4** (7.4-4) |
| `bookworm-sky1-settings` | 1.1.39 | **1.1.42** |
| Mesa | Ubuntu's own | **26.2.4 with the Sky1 fix** |
| Video firmware `cix-vpu-firmware` | 1.0.1-3 | 1.0.1-3 |

### Fixed
- **SSD "Unsafe Shutdowns" counter**: it went up at every boot, because the SSD was reset without being shut
  down. It is now shut down cleanly (10 reboots in a row with no increase).
- **Kernel crashes**: the GPU driver wrote into kernel memory by mistake every time the GPU was powered on.
  This is very probably the cause of several crashes, at boot or during use. All our previous ISOs have this
  bug: **the update is recommended for everyone**.
- **Session lost after a GPU hang**: when the kernel restarts the GPU, applications could crash, and sometimes
  the whole session. With the fixed Mesa, they resume after a pause of a few seconds.
- **Frozen desktop**: if GNOME stays stuck after losing Xwayland, the session is closed automatically after
  about 40 seconds and the login screen comes back, instead of having to cut the power.
- **No sound with a DisplayPort monitor**: sound now goes to the connected monitor by itself. A choice made in
  GNOME Settings still takes priority.

### Good to know
- **USB stick with Ventoy: use version 1.1.17.** On this board, 1.1.18 blocks the installer and 1.1.19 gives a
  black screen.
- **Some boards reboot by themselves**, whatever the system. The `cpuidle.off=1` setting seems to prevent it; it
  is being tested and is not enabled by default (see the README).
- **The board's HDMI port** is not yet tested with Linux 7.4. DisplayPort is tested.
- GPU hangs are rare but still possible. Suspend and HDR remain disabled.
- Snap applications (Firefox for example) use their own Mesa, without the fix.

### Tested
Full installation and first boot of both versions on a 16 GB Orange Pi 6 Plus: desktop, sound, video, screen
wake-up, wired network and Wi-Fi (Intel BE200 M.2 card).

### Already installed?
No need to reinstall. With the BOOKWORM APT repository (see "keeping up to date" in the README):

```bash
sudo apt update && sudo apt upgrade
sudo reboot
```

## Version 20261112
- Linux 7.3.1 (7.3.1-2), settings 1.1.39.
- Missing sound with some HDMI capture boxes (Elgato 4K S): fixed.
- Ubuntu 26.04.1: screen flickering in full-screen games, fixed.

## Version 20261101
- Linux 7.3.1 (7.3.1-1), settings 1.1.38.
