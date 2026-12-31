<p align="center">
  <img src="assets/prime-kernel-banner.jpg" alt="Prime-Kernel" width="100%" />
</p>

# Prime-Kernel

Custom Linux 6.12.97 kernel for the Samsung Galaxy A52s 5G (`SM-A528B` / `a52sxq`) running One UI 9 (Android 17).

## What's changed

- **ReSukiSU + SUSFS v2.3.0** built into the kernel (`inline` hooks, `ksuprune`, `open-redirect-walk` fix)
- `CONFIG_KSU_SUSFS_ENABLE_LOG=n` and `CONFIG_KSU_DEBUG=n` so SUSFS doesn't spam `dmesg`
- **EROFS** enabled (`ZIP`, `ZSTD`, high-priority per-CPU kthreads)
- **MGLRU** enabled by default (`CONFIG_LRU_GEN_ENABLED=y`)
- **TCP BBR** set as default (Westwood and Cubic still included)
- `CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y` to keep idle drain and heat down
- One UI 9 RAM Plus support (`/proc/<pid>/reclaim`) and all 296 One UI 9 vendor modules kept intact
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

## Recovery banner

```text
==========================================
 __  __         __       __ __      __
 |_) |_) | |\/| |_    |/ |_ |_) |\| |_ |
 |   | \ | |  | |_    |\ |_ | \ | | |_ |_
==========================================

------------------------------------------
        PRIME KERNEL  |  SM-A528B
------------------------------------------

  KERNEL       : 6.12.97
  FEATURES     : SUSFS | ReSukiSU
  FILESYSTEM   : EROFS
  OPTIMIZATION : BBR
  DEVELOPER    : Hyper-lx1
```

## License

See [LICENSE](LICENSE) (GPL-2.0).
