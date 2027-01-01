<p align="center">
  <img src="assets/prime-kernel-banner.jpg" alt="Prime-Kernel" width="100%" />
</p>

# Prime-Kernel

Custom Linux 6.12.97 kernel for the Samsung Galaxy A52s 5G (`SM-A528B` / `a52sxq`) running One UI 9 (Android 17).

## What's changed

- **ReSukiSU (`fb554f3`) + SUSFS v2.4.0** built into the kernel (`inline` hooks, `ksuprune`, `open-redirect-walk` fix, `priority_uid_filter`, `inode_setxattr` SELinux hide / #3996, compile-time `kallsyms` symbol hiding)
- Clean display names: `6.12.97-Prime-Kernel` in About Phone (`/proc/version`) and `Prime-Kernel-6.12.97` in manager (module `vermagic` kept intact)
- `NETLINK_SELINUX` broadcast filter for user/banking apps (`UID >= 10000`)
- `CONFIG_KSU_SUSFS_ENABLE_LOG=n` and `CONFIG_KSU_DEBUG=n` so SUSFS doesn't spam `dmesg`
- **EROFS** enabled (`ZIP`, `ZSTD`, high-priority per-CPU kthreads)
- **MGLRU** enabled by default (`CONFIG_LRU_GEN_ENABLED=y`)
- **TCP BBR** set as default (Westwood and Cubic still included)
- `CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y` to keep idle drain and heat down
- One UI 9 RAM Plus support (`/proc/<pid>/reclaim`), reworked Wi-Fi driver (`wlan.ko`, `icnss2.ko`, `sec_argos.ko`), low-battery modem DTB fix (`vph_modem*` removed), and all 296 vendor modules kept intact
- 27 stability patches for F2FS, UFS, exFAT, binder, suspend/timekeeping, and reclaim writeback
- Recovery installer keeps your ROM's own ramdisk, Android version, and security patch level, so it carries over across compatible One UI 9 updates

## Install

1. Boot into TWRP (or another custom recovery). Don't use Odin for `.zip` files.
2. Flash `Prime-Kernel-6.12.97-OneUI9-a52sxq.zip` from [Releases](../../releases).
3. Reboot. First boot takes around 25 seconds.
4. Install the ReSukiSU manager app to manage root and SUSFS.

Flashing backs up your current `boot`, `vendor_boot`, and `dtbo` partitions automatically before writing.

## Compatibility

- **Supported:** `SM-A528B` (`a52sxq`) on One UI 9 (Android 17)
- **Not supported:** One UI 8.0 (`5.4.302`) or other A52/A52s models

## Build from source

Workflows live under `.github/workflows/` and run directly on GitHub Actions:

- `prime-kernel-6.12.97.yml` — builds the `6.12.97` kernel image and modules with clang `r547379`, rustc `1.82.0`, and `pahole v1.29`
- `pack-oneui9-zip.yml` — checks vermagic + symbol CRCs against the One UI 9 vendor modules and packs the recovery zip

## License

See [LICENSE](LICENSE) (GPL-2.0).
