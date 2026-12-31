======================================================================
                    Prime-Kernel | SM-A528B (a52sxq)
             Maintainer: Hyper-lx1 | Linux 6.12 + SUSFS
======================================================================

FEATURES
  - Root Hide: ReSukiSU (built-in) + SUSFS (inline hooks, log off)
  - Filesystem: EROFS (ZIP + ZSTD + high-priority per-CPU kthreads)
  - Memory: Multi-Gen LRU (MGLRU) enabled + ZRAM LZ4/ZSTD/LZO-RLE
  - Network: TCP BBR default (+ Westwood + Cubic)
  - Efficiency: Power-efficient unbound workqueues for cooler idle
  - Safety: Automatic backup before flashing + restore zip included

INSTALL (TWRP / Recovery Sideload)
  1. Flash Prime-Kernel-<version>-a52sxq.zip
  2. Reboot to system (first boot takes ~25 s)
  3. Install the ReSukiSU manager APK to manage root and SUSFS

ROLL BACK
  Flash Prime-Kernel-Restore-a52sxq.zip in recovery. It verifies and
  restores the exact backup of boot, vendor_boot, and dtbo taken
  before installation.

IMPORTANT SAFETY NOTES
  - SM-A528B (Galaxy A52s 5G, a52sxq) only.
  - Never flash firmware with a higher bootloader bit than your phone.
  - Flash again after any ROM update.
  - Install log: /tmp/a52s-k612.log
======================================================================
