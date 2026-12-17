#!/usr/bin/env bash
set -euxo pipefail

# Switch EOL CentOS 7 yum repositories to official vault.centos.org archive
sed -i \
  -e 's|^mirrorlist=|#mirrorlist=|g' \
  -e 's|^#baseurl=http://mirror.centos.org|baseurl=https://vault.centos.org|g' \
  -e 's|^baseurl=http://mirror.centos.org|baseurl=https://vault.centos.org|g' \
  /etc/yum.repos.d/CentOS-*.repo

yum clean all
yum install -y gcc make perl bc elfutils-libelf-devel kmod kernel-devel

KVER="$(ls -1 /usr/src/kernels | sort -V | tail -n 1)"
echo "Detected CentOS 7 kernel headers: ${KVER}"
test -n "${KVER}"

make clean KVER="${KVER}" KSRC="/usr/src/kernels/${KVER}" || true
make -j"$(nproc)" ARCH=x86_64 KVER="${KVER}" KSRC="/usr/src/kernels/${KVER}" modules

test -s 88x2cu.ko
/sbin/modinfo 88x2cu.ko | tee modinfo.txt

VERMAGIC="$(/sbin/modinfo -F vermagic 88x2cu.ko)"
case "${VERMAGIC}" in
  "${KVER}"*) echo "Verified vermagic: ${VERMAGIC}" ;;
  *) echo "Unexpected vermagic: ${VERMAGIC}" >&2; exit 1 ;;
esac

rm -rf dist
PKG_DIR="rtl88x2cu-centos7-${KVER}"
mkdir -p "dist/${PKG_DIR}"
cp -v 88x2cu.ko 88x2cu.conf modinfo.txt README.md README_EN.md LICENSE "dist/${PKG_DIR}/"
(
  cd dist
  tar -czf "${PKG_DIR}.tar.gz" "${PKG_DIR}"
  sha256sum "${PKG_DIR}.tar.gz" "${PKG_DIR}/88x2cu.ko" > SHA256SUMS.txt
  echo "${KVER}" > KVER.txt
)

if [ -n "${HOST_UID:-}" ] && [ -n "${HOST_GID:-}" ]; then
  chown -R "${HOST_UID}:${HOST_GID}" dist
fi

rm -f modinfo.txt
make clean KVER="${KVER}" KSRC="/usr/src/kernels/${KVER}" || true
