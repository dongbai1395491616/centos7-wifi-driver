# RTL88x2CU Linux USB Wi-Fi Driver (CentOS 7.9 & Legacy Server Kernel Adapted)

[![Build CentOS 7 Kernel Module](https://github.com/dongbai1395491616/centos7-wifi-driver/actions/workflows/build-centos7.yml/badge.svg)](https://github.com/dongbai1395491616/centos7-wifi-driver/actions/workflows/build-centos7.yml)
[![License: GPL v2](https://img.shields.io/badge/License-GPL%20v2-blue.svg)](./LICENSE)
[![CentOS 7.9](https://img.shields.io/badge/CentOS-7.9%20(3.10.0--1160.el7)-932279.svg)](https://vault.centos.org/)
[![Kernel](https://img.shields.io/badge/Linux-3.10%20--%206.x-success.svg)](#why-upstream-drivers-fail-on-centos-79)

[简体中文](./README.md) | **English**

Linux out-of-tree USB dual-band (2.4G / 5G 802.11ac) wireless driver based on Realtek `rtl88x2cu` (`v5.14.0.3`), specifically adapted for **CentOS 7.9 / RHEL 7.9 (`3.10.0-1160.*.el7.x86_64`)** while preserving full compatibility with mainline Linux `4.x / 5.x / 6.x` kernels.

---

## Highlights

- **Out-of-the-box CentOS 7.9 compilation**: Cleanly handles Red Hat's backported `cfg80211` (~4.17) and `ndo_select_queue` APIs on `3.10.0-1160.el7` without breaking mainline kernel version guards.
- **Server-grade connection stability**: Disables Wi-Fi power management (`rtw_power_mgnt=0`) and USB autosuspend (`rtw_enusbss=0`) by default, and blacklists conflicting `rtw88_8822cu`.
- **Automated CentOS 7.9 CI & Releases**: Every push is built and verified via `modinfo` inside a `CentOS 7.9` container on GitHub Actions, publishing ready-to-use `88x2cu.ko` artifacts.

---

## Tested & Supported Devices

Check your adapter's `VID:PID` via `lsusb`:

| USB `VID:PID` | Chipset | Common Adapter Models | Status |
| :--- | :--- | :--- | :--- |
| **`0bda:c812`** | RTL8812CU / RTL8822CU | **COMFAST CF-812AC V2** (AC1300) | Verified on CentOS 7.9 hardware |
| `0bda:c82c` | RTL8822CU | Realtek 802.11ac USB NIC | Supported |
| `0bda:c82e` | RTL8822CU | Realtek 802.11ac USB NIC | Supported |
| `0bda:d820` | RTL8822CU | Realtek 802.11ac USB NIC | Supported |
| `0bda:d82b` | RTL8822CU | Realtek 802.11ac USB NIC | Supported |
| `13b1:0043` | RTL8812CU | Linksys WUSB6400M | Supported |

---

## Why Upstream Drivers Fail on CentOS 7.9

CentOS 7.9 reports a base kernel version of `3.10.0`, yet Red Hat backported the `cfg80211` wireless subsystem from Linux ~4.17 and the `ndo_select_queue` signature from Linux 3.14+. Upstream Realtek drivers gate both wireless and generic kernel APIs behind `LINUX_VERSION_CODE`, causing compile errors on EL7.9.

This repository introduces `RTW_RHEL79` and `RTW_CFG80211_VERSION` in [`include/osdep_service_linux.h`](./include/osdep_service_linux.h) so `cfg80211` guards resolve to `4.17.0` on RHEL/CentOS 7.9 while non-backported kernel APIs (`priv_destructor`, kernel timers/clocks) remain on `LINUX_VERSION_CODE`.

---

## Quick Start on CentOS 7.9

### 1. Install Build Dependencies

If your CentOS 7 yum repos still point to the retired `mirrorlist.centos.org`, switch them to `vault.centos.org` first:

```bash
sudo sed -i \
  -e 's|^mirrorlist=|#mirrorlist=|g' \
  -e 's|^#baseurl=http://mirror.centos.org|baseurl=https://vault.centos.org|g' \
  -e 's|^baseurl=http://mirror.centos.org|baseurl=https://vault.centos.org|g' \
  /etc/yum.repos.d/CentOS-*.repo
sudo yum clean all
sudo yum install -y gcc make perl bc elfutils-libelf-devel "kernel-devel-uname-r == $(uname -r)"
```

### 2. Build & Install

```bash
git clone https://github.com/dongbai1395491616/centos7-wifi-driver.git
cd centos7-wifi-driver

make -j"$(nproc)"
sudo make install
sudo cp -v 88x2cu.conf /etc/modprobe.d/88x2cu.conf
sudo depmod -a
sudo modprobe -r rtw88_8822cu 2>/dev/null || true
sudo modprobe 88x2cu
```

Alternatively, with DKMS (`sudo yum install -y epel-release dkms`):

```bash
NO_EDIT=1 ./dkms-install.sh
```

Or build in Docker from any Linux host:

```bash
docker run --rm -v "$PWD:/src" -w /src centos:centos7.9.2009 bash /src/scripts/ci-build-centos7.sh
```

---

## Credits & License

- Upstream driver: Realtek `rtl88x2cu` `v5.14.0.3`
- Kernel 6.x fixes & modprobe configuration references: [morrownr/8821cu-20210916](https://github.com/morrownr/8821cu-20210916) and [cilynx/rtl88x2bu](https://github.com/cilynx/rtl88x2bu)
- Licensed under the **[GNU General Public License v2.0 (GPL-2.0)](./LICENSE)**.
