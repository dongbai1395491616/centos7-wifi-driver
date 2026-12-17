# RTL88x2CU Linux 无线网卡驱动（CentOS 7.9 / 适配服务器老内核）

[![Build CentOS 7 Kernel Module](https://github.com/dongbai1395491616/centos7-wifi-driver/actions/workflows/build-centos7.yml/badge.svg)](https://github.com/dongbai1395491616/centos7-wifi-driver/actions/workflows/build-centos7.yml)
[![License: GPL v2](https://img.shields.io/badge/License-GPL%20v2-blue.svg)](./LICENSE)
[![CentOS 7.9](https://img.shields.io/badge/CentOS-7.9%20(3.10.0--1160.el7)-932279.svg)](https://vault.centos.org/)
[![Kernel](https://img.shields.io/badge/Linux-3.10%20--%206.x-success.svg)](#技术说明为什么原版驱动在-centos-79-上编译失败)

**简体中文** | [English](./README_EN.md)

基于 Realtek `rtl88x2cu`（`v5.14.0.3`）维护的 Linux USB 双频（2.4G / 5G 802.11ac）无线网卡驱动，专为**适配服务器老内核**（如 **CentOS 7.9 / RHEL 7.9 `3.10.0-1160.*.el7.x86_64`**）与工作站长期稳定在线设计，重点解决了老内核 因内核回移（Backport）API 导致的编译失败与断流问题，同时保持对主线 Linux `4.x / 5.x / 6.x` 内核的向后兼容。

---

## 核心特性

- **开箱支持 CentOS 7.9**：精准适配 Red Hat 在 `3.10.0-1160.el7` 上回移的 `cfg80211` 与 `ndo_select_queue` 接口，不破坏主线内核条件编译。
- **高稳定性默认参数**：默认关闭无线省电（`rtw_power_mgnt=0`）与 USB 自动挂起（`rtw_enusbss=0`），并自动屏蔽冲突内核模块 `rtw88_8822cu`，消除高延迟与间歇断连。
- **支持 DKMS 与手动编译**：兼容 CentOS 7 无 `editor` 命令环境，支持一键编译安装或随内核升级自动重编。
- **GitHub Actions 持续集成**：每次提交自动在官方 `CentOS 7.9` 容器中编译校验 `88x2cu.ko` 并产出预编译包。

---

## 支持设备（部分常见型号）

插入网卡后可通过 `lsusb` 查看 `VID:PID`：

| USB `VID:PID` | 芯片方案 | 常见代表型号 / 品牌 | 验证状态 |
| :--- | :--- | :--- | :--- |
| **`0bda:c812`** | RTL8812CU / RTL8822CU | **COMFAST CF-812AC V2**（AC1300 双频） | CentOS 7.9 实机验证 |
| `0bda:c82c` | RTL8822CU | Realtek 802.11ac USB NIC（多合一/双频公版） | 驱动原生支持 |
| `0bda:c82e` | RTL8822CU | Realtek 802.11ac USB NIC | 驱动原生支持 |
| `0bda:d820` | RTL8822CU | Realtek 802.11ac USB NIC | 驱动原生支持 |
| `0bda:d82b` | RTL8822CU | Realtek 802.11ac USB NIC | 驱动原生支持 |
| `13b1:0043` | RTL8812CU | Linksys WUSB6400M | 驱动原生支持 |

> 注：若网卡首次插入被识别为虚拟光驱（自带 Windows 驱动盘模式，如 `0bda:1a2b`），请先使用 `usb_modeswitch` 切换至网卡模式。

---

## 技术说明：为什么原版驱动在 CentOS 7.9 上编译失败？

CentOS 7.9 的基础内核版本号为 `3.10.0`（`LINUX_VERSION_CODE` 对应 `3.10`），但 Red Hat 在维护 `3.10.0-1160.el7` 时**独立回移了来自 Linux 4.17 时代的 `cfg80211` 无线子系统以及 3.14+ 的 `ndo_select_queue` 网络队列签名**。

原版驱动直接用 `LINUX_VERSION_CODE` 同时控制无线子系统和普通内核 API，因此在 CentOS 7.9 上会出现结构体成员缺失、函数指针签名不匹配等编译报错。本仓库通过干净的双层宏拆分解决（详见 [`include/osdep_service_linux.h`](./include/osdep_service_linux.h)）：

1. **拆分 `cfg80211` 版本宏**：检测到 `RHEL_MAJOR == 7 && RHEL_MINOR == 9` 时，将 `RTW_CFG80211_VERSION` 映射为 `KERNEL_VERSION(4, 17, 0)`，其余平台保持等于 `LINUX_VERSION_CODE`；
2. **保留基础内核 API 宏**：`net_device` 析构（`priv_destructor`）与内核时钟 API 等未回移接口继续走真实的 `LINUX_VERSION_CODE`；
3. **对齐 `ndo_select_queue`**：为 `RTW_RHEL79` 启用含 `accel_priv` 与 `select_queue_fallback_t` 的三/四参数回移签名。

---

## 快速开始（CentOS 7.9）

### 1. 准备编译环境

> **提示**：CentOS 7 已于 2024 年 6 月停止官方镜像维护（EOL）。若 `yum` 报 `Cannot find a valid baseurl`，请先将软件源切至官方归档源 `vault.centos.org`：
> ```bash
> sudo sed -i \
>   -e 's|^mirrorlist=|#mirrorlist=|g' \
>   -e 's|^#baseurl=http://mirror.centos.org|baseurl=https://vault.centos.org|g' \
>   -e 's|^baseurl=http://mirror.centos.org|baseurl=https://vault.centos.org|g' \
>   /etc/yum.repos.d/CentOS-*.repo
> sudo yum clean all
> ```

安装与**当前运行内核版本严格一致**的 `kernel-devel` 及编译工具：

```bash
sudo yum install -y gcc make perl bc elfutils-libelf-devel "kernel-devel-uname-r == $(uname -r)"
```

> 若提示找不到完全匹配当前 `$(uname -r)` 的 `kernel-devel`，可先 `sudo yum update -y kernel kernel-devel && sudo reboot` 重启进入最新 `3.10.0-1160.119.1.el7.x86_64` 内核后再编译。

### 2. 编译与安装

克隆本仓库：

```bash
git clone https://github.com/dongbai1395491616/centos7-wifi-driver.git
cd centos7-wifi-driver
```

#### 方式一：常规 Make 编译安装（推荐，零额外依赖）

```bash
make -j"$(nproc)"
sudo make install
sudo cp -v 88x2cu.conf /etc/modprobe.d/88x2cu.conf
sudo depmod -a
sudo modprobe -r rtw88_8822cu 2>/dev/null || true
sudo modprobe 88x2cu
```

#### 方式二：DKMS 安装（升级小版本内核自动重编）

需先安装 EPEL 源中的 `dkms`（`sudo yum install -y epel-release dkms`）：

```bash
NO_EDIT=1 ./dkms-install.sh
```

#### 方式三：任意机器 Docker 一键交叉构建 CentOS 7 模块

```bash
docker run --rm -v "$PWD:/src" -w /src centos:centos7.9.2009 bash /src/scripts/ci-build-centos7.sh
# 产物位于 ./dist/rtl88x2cu-centos7-*/88x2cu.ko
```

#### 方式四：直接下载预编译模块

如果目标机器运行的是最新 CentOS 7.9 内核 `3.10.0-1160.119.1.el7.x86_64`，可直接从本仓库 [Releases](https://github.com/dongbai1395491616/centos7-wifi-driver/releases) 或 [GitHub Actions Artifacts](https://github.com/dongbai1395491616/centos7-wifi-driver/actions) 下载已编译好的 `88x2cu.ko`（需确认 `modinfo -F vermagic 88x2cu.ko` 与目标机器 `uname -r` 一致）。

---

## 验证与连接 Wi-Fi

```bash
# 1. 确认模块已加载及参数生效
lsmod | grep 88x2cu
modinfo 88x2cu | head -n 15

# 2. 使用 NetworkManager 扫描并连接 Wi-Fi
nmcli radio wifi on
nmcli dev wifi list --rescan yes
sudo nmcli dev wifi connect "你的WiFi名称" password "你的密码"
```

---

## 稳定性与功耗调优（`/etc/modprobe.d/88x2cu.conf`）

仓库自带的 [`88x2cu.conf`](./88x2cu.conf) 已针对服务器/工作站长时间在线场景调优：

```ini
blacklist rtw88_8822cu
options 88x2cu rtw_drv_log_level=1 rtw_vht_enable=1 rtw_power_mgnt=0 rtw_enusbss=0
```

- `rtw_power_mgnt=0`：关闭网卡芯片无线省电模式（避免吞吐骤降和 ping 抖动）；
- `rtw_enusbss=0`：关闭 USB 3.0 自动休眠（防止长时间空闲后网卡掉线失联）；
- `rtw_vht_enable=1`：开启 5GHz 802.11ac VHT 高速模式。

---

## 卸载驱动

- **Make 安装的卸载**：
  ```bash
  sudo modprobe -r 88x2cu
  sudo make uninstall
  sudo rm -f /etc/modprobe.d/88x2cu.conf
  ```
- **DKMS 安装的卸载**：
  ```bash
  ./dkms-remove.sh
  sudo rm -f /etc/modprobe.d/88x2cu.conf
  ```

---

## 致谢与开源协议

- 原始驱动基线来自 Realtek `rtl88x2cu` `v5.14.0.3`（COMFAST 官方源码包）；
- 高版本 Linux 6.x 兼容及社区配置参考了 [morrownr/8821cu-20210916](https://github.com/morrownr/8821cu-20210916) 与 [cilynx/rtl88x2bu](https://github.com/cilynx/rtl88x2bu)；
- 本仓库遵循 **[GNU General Public License v2.0 (GPL-2.0)](./LICENSE)** 开源协议。
