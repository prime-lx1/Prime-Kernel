<p align="center">
  <img src="assets/prime-kernel-banner.jpg" alt="Prime-Kernel Banner" width="100%" />
</p>

<h1 align="center">Prime-Kernel 6.12</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Device-SM--A528B%20(a52sxq)-00bcd4?style=flat-square" />
  <img src="https://img.shields.io/badge/Linux-6.12.97%20%7C%206.12.81-2ea44f?style=flat-square" />
  <img src="https://img.shields.io/badge/SUSFS-v2.3.0%20Stealth-ff6b35?style=flat-square" />
  <img src="https://img.shields.io/badge/Maintainer-Hyper--lx1-1f6feb?style=flat-square" />
</p>

<p align="center">
  <strong>Custom Linux 6.12 kernel suite for Samsung Galaxy A52s 5G (<code>SM-A528B</code> / Snapdragon 778G)</strong><br />
  <em>Built for stealth. Tuned for speed, battery efficiency, and lower heat.</em>
</p>

---

## Highlights

- **Root Hide (Priority #1):**
  - Built-in **ReSukiSU** (`CONFIG_KSU=y`, inline hooks — no `kernelsu.ko`, no `/ksuinit`, no `rdinit=`)
  - **SUSFS** (`sus_path`, `sus_mount`, `sus_kstat`, `spoof_uname`, `hide_ksu_susfs_symbols`, `spoof_cmdline_or_bootconfig`, `open_redirect`, `sus_map`)
  - **Stealth Defaults:** `CONFIG_KSU_SUSFS_ENABLE_LOG=n` (zero SUSFS noise in `dmesg`), `CONFIG_KSU_DEBUG=n`
  - **6.12.97 extras:** `ksuprune` hardening + `open-redirect-walk` RCU race fix
- **EROFS Ready:** `CONFIG_EROFS_FS=y`, ZIP, ZSTD, file-backed, high-priority per-CPU kthreads
- **Performance & Memory:**
  - **Multi-Gen LRU (MGLRU)** enabled by default (`CONFIG_LRU_GEN_ENABLED=y`)
  - **TCP BBR** set as default congestion control (with Westwood + Cubic available)
  - **ZRAM LZ4** default option + One UI 9 RAM Plus support (`zram97.patch` + `/proc/<pid>/reclaim`)
  - 27 stability/F2FS/UFS/suspend/reclaim patches in the `6.12.97` build
- **Cooler Operation & Idle Efficiency:**
  - `CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y` (routes eligible unbound workqueues to efficiency cores)
  - Optional Clang **ThinLTO** toggle in the `6.12.97` workflow
- **Branded Recovery Installer:**
  - Bold **`Prime-Kernel`** ASCII art banner shown immediately when flashing in TWRP / recovery
  - Automatic backup of `boot`, `vendor_boot`, and `dtbo` before writing + matching **Restore zip**

---

## GitHub Actions Builds

Go to the **Actions** tab and run either workflow:

| Workflow | Kernel Base | Target | Output |
|---|---|---|---|
| **Prime-Kernel 6.12.97 (One UI 9 + SUSFS)** | `android16-6.12-2026-12_r5` + `r7` delta (`6.12.97`) | **One UI 9 port** (with `ksuprune`, RAM Plus, 27 stability patches) | `Prime-Kernel-6.12.97-*.tar.gz` (`Image`, `System.map`, `Module.symvers`, `zram.ko`, configs) |
| **Prime-Kernel 6.12.81 Flashable Zip** | `android16-6.12-2026-06_r3` (`6.12.81`) | Ready-to-flash recovery `.zip` with **CRC ABI gate** & **`Prime-Kernel` banner** | `Prime-Kernel-6.12.81-a52sxq.zip` + `Prime-Kernel-Restore-a52sxq.zip` |

> **Important compatibility note (One UI vs AOSP-style):**  
> Kernel modules (`.ko`) are strictly matched to their exact kernel version (`vermagic` + modversion CRCs).  
> - Never mix a `6.12.97` `Image` with `6.12.81` vendor modules (it will fail to load modules).  
> - The default `base_zip_url` in the `6.12.81` zip workflow is for AOSP/LineageOS-style builds; for a **One UI 9 port**, pass your matching One UI 9 `6.12.81` base zip URL or pair the `6.12.97` `Image` with matching `6.12.97` One UI modules (`kernelrelease=6.12.97-4k-g11eb79be566c` for drop-in compatibility).

### Repacking Your Own Base Zip

```bash
bash scripts/repack-prime-zip.sh <compatible-base.zip> <Prime-Kernel-Image> ./out/zip 6.12.97
```

---

## Recovery Banner

When flashing starts in TWRP or recovery, you'll see:

```text
==========================================
 __  __         __       __ __      __
 |_) |_) | |\/| |_    |/ |_ |_) |\| |_ |
 |   | \ | |  | |_    |\ |_ | \ | | |_ |_
==========================================

------------------------------------------
        PRIME KERNEL  |  SM-A528B
------------------------------------------

  KERNEL       : 6.12.81
  FEATURES     : SUSFS | ReSukiSU
  FILESYSTEM   : EROFS
  OPTIMIZATION : BBR
  DEVELOPER    : Hyper-lx1
```

---

## License

This repository is distributed under the terms in [LICENSE](LICENSE) (GPL-2.0 for Linux kernel work and patches).
