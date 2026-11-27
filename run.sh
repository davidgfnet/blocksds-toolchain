#!/bin/bash

set -e

# Builds a gcc-picolibc-ARM toolchain with blocksds
# Places the toolchain in the "./toolchain/" directory.
# It downloads any necessary sources and validates them.

GCC_VER="16.2.0"
BINUTILS_VER="2.47"
PICOLIBC_VER="1.8.12"
BLOCKSDS_VER="da93ad5cda6f3aea01769959b3ef7b3c5dd93673"  # Ver 1.25.0

BINUTILS_URL=(
  "https://ftp.gnu.org/gnu/binutils/binutils-${BINUTILS_VER}.tar.xz"
  "https://sourceware.org/pub/binutils/releases/binutils-${BINUTILS_VER}.tar.xz"
)
GCC_URL=(
  "https://ftp.gnu.org/gnu/gcc/gcc-${GCC_VER}/gcc-${GCC_VER}.tar.xz"
  "https://sourceware.org/pub/gcc/releases/gcc-${GCC_VER}/gcc-${GCC_VER}.tar.xz"
)
PICOLIBC_URL=(
  "https://github.com/picolibc/picolibc/releases/download/${PICOLIBC_VER}/picolibc-${PICOLIBC_VER}.tar.xz"
)
BLOCKSDS_URL="https://codeberg.org/blocksds/sdk.git"

BINUTILS_SUM="154ab23b60070e8f27013c22977f1129425d67d1e8acd6e13010e617811e4cff"
GCC_SUM="e6738e29597f733270731aa90600f37ffdc045079dfc27ec7e8192cc81085c3e"
PICOLIBC_SUM="64e8c412e1c40fa6eb1a72d2b5cdbcbfe6ceca4cbea454edbad54557ffc747fa"


# Clean up and start from anew
rm -rf toolchain/ build/
mkdir -p download/
mkdir -p toolchain/
mkdir -p build/

TOOLCHAIN_PATH=`realpath toolchain`

# Setup env vars
export PATH="${TOOLCHAIN_PATH}/bin:${PATH}"

checksum() {
  printf '%s  %s\n' "$1" "$2" | sha256sum --check
}

downfile() {
  file="$(basename "$2")"
  echo "$file"
  if [ -f "download/$file" ]; then
    if ! checksum "$1" "download/$file"; then
      echo "Checksum error"
      exit 1
    fi
    return 0
  fi
  # Try all mirrors until one gives us a file with the right checksum (some
  # mirrors return error/captcha pages with a 200 status code)
  for url in "${@:2}"; do
    echo "Trying $url"
    if wget -O "download/$file" "$url" && checksum "$1" "download/$file"; then
      return 0
    fi
    echo "Download failed or wrong checksum, trying next mirror"
    rm -f "download/$file"
  done
  echo "Checksum error"
  exit 1
}

checkgit() {
  # Checkout git repo at specific commit
  if [ ! -f "download/${1}.tar.xz" ]; then
    git clone "$2" "download/${1}"
    (cd "download/${1}" && git checkout "$3" && git submodule update --init --recursive)
    (cd "download/" && tar cfJ "${1}.tar.xz" "${1}" && rm -rf "${1}")
  fi
}

# Download and check files if needed
downfile "$BINUTILS_SUM" "${BINUTILS_URL[@]}"
downfile "$GCC_SUM" "${GCC_URL[@]}"
downfile "$PICOLIBC_SUM" "${PICOLIBC_URL[@]}"
checkgit "blocksds-${BLOCKSDS_VER}" "$BLOCKSDS_URL" "$BLOCKSDS_VER"

# Extra packages (see pkgs/README.md), built in file name order
PKG_FILES=( $(ls pkgs/[0-9]*.sh | sort) )

# Parses a git source "name::git+URL#commit=REV" (or #tag=REV)
# Outputs "name URL REV"
pkg_parse_git() {
  local name="${1%%::*}"
  local rest="${1#*::git+}"
  local url="${rest%%#*}"
  local rev="${rest#*#}"
  rev="${rev#*=}"
  echo "$name" "$url" "$rev"
}

pkg_download() {
  (
    source "$1"
    for i in "${!source[@]}"; do
      if [[ "${source[$i]}" == *::git+* ]]; then
        read -r name url rev < <(pkg_parse_git "${source[$i]}")
        checkgit "${name}-${rev}" "$url" "$rev"
      else
        downfile "${sha256sums[$i]}" ${source[$i]}
      fi
    done
  )
}

for pkg in "${PKG_FILES[@]}"; do
  pkg_download "$pkg"
done

if [ "$#" -gt 0 ]; then
  if [ "$1" == "download" ]; then
    exit 0   # Only download!
  fi
fi

# Extract files in the build directory
(cd build && tar xf "../download/binutils-${BINUTILS_VER}.tar.xz")
(cd build && tar xf "../download/gcc-${GCC_VER}.tar.xz")
(cd build && tar xf "../download/picolibc-${PICOLIBC_VER}.tar.xz")
(cd build && tar xf "../download/blocksds-${BLOCKSDS_VER}.tar.xz")

# Apply any necessary patches
(cd build/gcc-${GCC_VER} && patch -p1 < ../../patches/gcc15-poison-system-directories.patch)

# Clear OS flags
unset CXXFLAGS
unset CFLAGS
unset LDFLAGS
# Ubuntu likes to override this :D TODO: Fix upsteam
unset V

# Configure and build binutils for ARM
(cd build/binutils-${BINUTILS_VER} && mkdir build)

pushd build/binutils-${BINUTILS_VER}/build
  ../configure --target=arm-none-eabi \
               --prefix="${TOOLCHAIN_PATH}" \
               --enable-interwork \
               --enable-multilib \
               --with-float=soft \
               --disable-gprof \
               --disable-nls \
               --disable-shared \
               --disable-sim \
               --disable-werror \
               --enable-ld-default \
               --enable-threads \
               --enable-lto \
               --enable-plugins 

  make -j$(nproc) all
  make install-strip
popd

# Do Gcc phase 1 now (just C, no libc support yet)
(cd build/gcc-${GCC_VER} && mkdir build-phase1)

pushd build/gcc-${GCC_VER}/build-phase1
  ../configure --target=arm-none-eabi \
               --prefix="${TOOLCHAIN_PATH}" \
               --enable-poison-system-directories \
               --enable-interwork \
               --enable-multilib \
               --without-headers \
               --enable-plugins \
               --disable-bootstrap \
               --disable-gcov \
               --disable-nls \
               --disable-shared \
               --disable-werror \
               --disable-libquadmath \
               --disable-libssp \
               --enable-languages=c \
               --disable-libunwind-exceptions \
               --disable-threads \
               --with-gnu-as \
               --with-gnu-ld

  make -j$(nproc) all
  make install-strip
popd

# We proceed to build picolibc with the current gcc1 phase1
(cd build/picolibc-${PICOLIBC_VER} && mkdir build)

(cd build/picolibc-${PICOLIBC_VER} && patch -p1 < ../../patches/picolibc_32bit_types.patch)
(cd build/picolibc-${PICOLIBC_VER} && patch -p1 < ../../patches/picolibc_dirent.patch)
(cd build/picolibc-${PICOLIBC_VER} && patch -p1 < ../../patches/picolibc_ioctl_varags.patch)

pushd build/picolibc-${PICOLIBC_VER}/build

  meson setup \
          --cross-file=../../../patches/cross-thumb.txt \
          -Dmultilib=true \
          -Dpicocrt=false \
          -Dpicocrt-lib=false \
          -Dsemihost=false \
          -Dspecsdir=none \
          -Dtests=false \
          -Dfast-bufio=true \
          -Dio-long-long=true \
          -Dio-pos-args=true \
          -Dio-percent-b=true \
          -Dposix-console=true \
          -Dformat-default=double \
          -Dprefix="${TOOLCHAIN_PATH}" \
          -Dlibdir=arm-none-eabi/lib \
          -Dincludedir=arm-none-eabi/include \
          ..

  ninja
  ninja install

  # Remove linkerscripts (provided by the SDK) and add spec file
  rm "${TOOLCHAIN_PATH}/arm-none-eabi/lib/"picolibc*.ld
  cp ../../../patches/picolibc.specs "${TOOLCHAIN_PATH}/arm-none-eabi/lib/"

popd


# Now proceed with gcc phase 2, that includes C++
(cd build/gcc-${GCC_VER} && mkdir build-phase2)

pushd build/gcc-${GCC_VER}/build-phase2
  ../configure --target=arm-none-eabi \
               --prefix="${TOOLCHAIN_PATH}" \
               --with-sysroot="${TOOLCHAIN_PATH}/arm-none-eabi" \
               --with-native-system-header-dir="/include" \
               --enable-poison-system-directories \
               --with-newlib \
               --enable-interwork \
               --enable-multilib \
               --enable-plugins \
               --disable-gcov \
               --disable-nls \
               --disable-shared \
               --disable-werror \
               --disable-libquadmath \
               --disable-libssp \
               --enable-languages=c,c++ \
               --disable-libunwind-exceptions \
               --disable-threads \
               --with-gnu-as \
               --with-gnu-ld

  make -j$(nproc) all
  make install-strip
popd

# Go ahead and install the actual SDK
pushd build/blocksds-${BLOCKSDS_VER}
  # Point to the toolchain
  export ARM_NONE_EABI_PATH=${TOOLCHAIN_PATH}/bin/

  BLOCKSDS=$PWD make -j`nproc`
  mkdir -p "${TOOLCHAIN_PATH}/blocksds"
  INSTALLDIR="${TOOLCHAIN_PATH}/blocksds" make install

  # Install docs, examples, templates and tests (like the blocksds-docs package)
  for d in docs examples templates tests; do
    cp -aR "$d" "${TOOLCHAIN_PATH}/blocksds/"
  done
popd



# Build and install the extra packages (see pkgs/README.md)
export SYSROOT="${TOOLCHAIN_PATH}/arm-none-eabi"
export BLOCKSDS="${TOOLCHAIN_PATH}/blocksds"
export BLOCKSDSEXT="${BLOCKSDS}/external"
export ARM_NONE_EABI_PATH="${TOOLCHAIN_PATH}/bin/"
export DOWNLOAD_PATH="$(realpath download)"
export patchdir="$(realpath pkgs/patches)"
mkdir -p "${BLOCKSDSEXT}"

pkg_build() {
  (
    source "$1"
    export srcdir="$(realpath -m "build/pkgs/$(basename "$1" .sh)")"
    echo "Building package ${pkgname} ${pkgver} ..."

    rm -rf "$srcdir" && mkdir -p "$srcdir"
    for i in "${!source[@]}"; do
      if [[ "${source[$i]}" == *::git+* ]]; then
        read -r name url rev < <(pkg_parse_git "${source[$i]}")
        (cd "$srcdir" && tar xf "${DOWNLOAD_PATH}/${name}-${rev}.tar.xz" && mv "${name}-${rev}" "${name}")
      else
        local first=( ${source[$i]} )
        (cd "$srcdir" && tar xf "${DOWNLOAD_PATH}/$(basename "${first[0]}")")
      fi
    done

    # Each step starts in $srcdir (like makepkg does)
    if declare -F prepare > /dev/null; then
      (cd "$srcdir"; prepare)
    fi
    (cd "$srcdir"; build)
    (cd "$srcdir"; package)
  )
}

for pkg in "${PKG_FILES[@]}"; do
  pkg_build "$pkg"
done
