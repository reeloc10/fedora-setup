# File: init_lldb_for_zig.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"

mkdir -p "$SYSROOT" "$PACKAGES"


# dnf download lldb --source
# rpm --checksig llvm-23.1.8-2.fc45.src.rpm
# rpm2cpio llvm-23.1.8-2.fc45.src.rpm | cpio -idmv
# nvim ./llvm.spec

# Build dependencies:
# clang-devel-23.1.8-2.fc45.x86_64
# clang-libs-23.1.8-2.fc45.x86_64
# clang-resource-filesystem-23.1.8-2.fc45.x86_64
# libedit-devel-3.1-60.20260512cvs.fc45.x86_64
# libxml2-devel-2.15.4-1.fc45.x86_64
# libzstd-devel-1.6.0-1.fc45.x86_64
# llvm-devel-23.1.8-2.fc45.x86_64
# llvm-filesystem-23.1.8-2.fc45.x86_64
# llvm-googletest-23.1.8-2.fc45.x86_64
# llvm-libs-23.1.8-2.fc45.x86_64
# llvm-23.1.8-2.fc45.x86_64
# llvm-static-23.1.8-2.fc45.x86_64
# llvm-test-23.1.8-2.fc45.x86_64
# ncurses-c++-libs-6.6-3.fc45.x86_64
# ncurses-devel-6.6-3.fc45.x86_64
# python3-3.15.3-1.fc45.x86_64
# python3-libs-3.15.3-1.fc45.x86_64
# python3-devel-3.15.3-1.fc45.x86_64
# swig-4.5.1-1.fc45.x86_64
# xz-devel-5.8.3-2.fc45.x86_64
# zlib-ng-compat-devel-2.3.3-6.fc45.x86_64

# Dependencies inherited from main sysroot:
# ln -s /usr/lib64/libz.so.1 /var/tmp/isolation/sysroot/usr/lib64/libz.so.1\n
# ln -s /usr/lib64/libzstd.so.1 /var/tmp/isolation/sysroot/usr/lib64/libzstd.so.1\n
# ln -s /usr/lib64/libgcc_s.so.1 /var/tmp/isolation/sysroot/usr/lib64/libgcc_s.so.1\n

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/sources/llvm-project-23.1.8.src /llvm-project-23.1.8.src \
  --bind /var/tmp/isolation/clones/llvm_build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /var/tmp/isolation/sysroot/usr/include /usr/include \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /sysroot/usr/bin/cmake -G Ninja \
  -B /build -S /llvm-project-23.1.8.src/lldb \
  -DCMAKE_SYSROOT=/sysroot \
  -DCMAKE_BUILD_TYPE=Release \
  -DLLDB_ENABLE_PYTHON=ON \
  -DLLDB_ENABLE_SWIG=ON \
  -DSWIG_DIR=/sysroot/usr/share/swig/4.5.1 \
  -DZLIB_INCLUDE_DIR=/sysroot/usr/include \
  -DZLIB_LIBRARY=/sysroot/usr/lib64/libz.so \
  -Dzstd_INCLUDE_DIR=/sysroot/usr/include \
  -Dzstd_LIBRARY=/sysroot/usr/lib64/libzstd.so \
  -DCMAKE_C_COMPILER=/sysroot/usr/bin/clang \
  -DCMAKE_CXX_COMPILER=/sysroot/usr/bin/clang++ \
  -DPython3_EXECUTABLE=/sysroot/usr/bin/python3 \
  -DCMAKE_PREFIX_PATH=/sysroot/usr \
  -DLLVM_INCLUDE_TESTS=OFF \
  -DLLDB_EXTERNAL_CLANG_RESOURCE_DIR=/sysroot/usr/lib/clang/23 \
  -DCMAKE_FIND_ROOT_PATH=/sysroot

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/sources/llvm-project-23.1.8.src /llvm-project-23.1.8.src \
  --bind /var/tmp/isolation/clones/llvm_build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib /usr/lib \
  --ro-bind /usr/lib/clang /sysroot/usr/lib/clang \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /var/tmp/isolation/sysroot/usr/include /usr/include \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  --setenv SWIG_LIB /sysroot/usr/share/swig/4.5.1 \
  /sysroot/usr/bin/ninja-build -C /build -j2

echo "Completed"

exit 0
