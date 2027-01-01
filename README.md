<p align="center">
  <img src="assets/prime-kernel-banner.jpg" alt="Prime-Kernel" width="100%" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Linux-6.12.97-0ea5e9?style=flat-square&logo=linux&logoColor=white" alt="Linux 6.12.97" />
  <img src="https://img.shields.io/badge/Device-SM--A528B%20(a52sxq)-1f2937?style=flat-square" alt="SM-A528B" />
  <img src="https://img.shields.io/badge/OS-Android%2017%20%7C%20One%20UI%209-2563eb?style=flat-square&logo=android&logoColor=white" alt="Android 17 One UI 9" />
  <img src="https://img.shields.io/badge/SUSFS-v2.4.0-0891b2?style=flat-square" alt="SUSFS v2.4.0" />
  <img src="https://img.shields.io/badge/License-GPL--2.0-4b5563?style=flat-square" alt="GPL-2.0" />
</p>

# Prime-Kernel

Custom Linux `6.12.97` kernel for the Samsung Galaxy A52s 5G (`SM-A528B` / `a52sxq`), built for daily stability, strong battery backup, low heat, and built-in root hiding on Android 17 (One UI 9).

## Features

- **Root & Stealth**
  - Built-in **ReSukiSU** (`inline` hooks, `ksuprune`) + **SUSFS `v2.4.0`**
  - `inode_setxattr` / `post_setxattr` SELinux hide (`#3996`), `status.c` seqno/policyload hiding, compile-time `kallsyms` symbol hiding, and `CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y`
  - `NETLINK_SELINUX` broadcast filter for user and banking apps (`UID >= 10000`)
  - `open-redirect-walk` RCU fix and quiet `dmesg` (`ENABLE_LOG=n`, `KSU_DEBUG=n`)
- **Performance & Memory**
  - **MGLRU** enabled by default (`CONFIG_LRU_GEN_ENABLED=y`)
  - **ZRAM** with `lz4` default, `zstd` / `lzo-rle` support, `ZRAM_MULTI_COMP`, and writeback
  - **EROFS** enabled (`ZIP`, `ZSTD`, high-priority per-CPU kthreads)
  - `CONFIG_RELR=y` and `CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y`
  - One UI 9 RAM Plus support (`/proc/<pid>/reclaim`)
- **Battery & Connectivity**
  - `CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y`, `NO_HZ_IDLE`, and `HZ=250` for low idle drain and thermals
  - Default **TCP BBR** congestion control (Westwood and Cubic included)
  - Reworked Wi-Fi driver (`wlan.ko`, `icnss2.ko`, `sec_argos.ko`) with faster stall recovery
  - Removed low-battery modem throttling (`vph_modem*`) from `vendor_boot.dtb`
- **Stability**
  - 27 stability patches covering F2FS, UFS, exFAT, binder, networking, suspend/timekeeping, and reclaim writeback
  - Full compatibility with all 296 One UI 9 vendor modules (`vermagic` and symbol CRCs verified)
  - Keeps your ROM's own ramdisk, Android version, and security patch level intact

## Compatibility

| Device | Codename | OS / ROM | Status |
| :--- | :--- | :--- | :--- |
| Galaxy A52s 5G (`SM-A528B`) | `a52sxq` | Android 17 (One UI 9) | Stable |

## Installation

> Always back up your current `boot`, `vendor_boot`, and `dtbo` partitions before flashing a custom kernel. Use at your own risk.

1. Download `Prime-Kernel-6.12.97-OneUI9-a52sxq.zip` from [Releases](../../releases).
2. Boot into custom recovery (**OrangeFox** / **TWRP**). Don't use Odin for `.zip` files.
3. Flash the zip. Your existing `boot`, `vendor_boot`, and `dtbo` partitions are backed up automatically before writing.
4. Reboot to System (first boot takes around 25 seconds).
5. Install the **ReSukiSU / BakaSU** manager app to manage root and SUSFS.

## Building from Source

Builds run directly on GitHub Actions using the workflows under `.github/workflows/`:

- `prime-kernel-6.12.97.yml` — compiles the `6.12.97` kernel image and modules with AOSP Clang `r547379`, Rust `1.82.0`, and `pahole v1.29` (enforces `CONFIG_GENDWARFKSYMS=y`)
- `pack-oneui9-zip.yml` — verifies `vermagic` and all 16,618 symbol CRCs across the 296 vendor modules and packs the recovery zip

## Credits

- Linux Kernel community & Google Android Common Kernel (`android16-6.12`)
- [ReSukiSU](https://github.com/ReSukiSU/ReSukiSU) / BakaSU
- [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) by simonpunk

## License

Licensed under the **GNU General Public License v2.0 (GPL-2.0)**. See [LICENSE](LICENSE).
