# Based on blocksds-libcurl PKGBUILD by Antonio Niño Díaz.
#
# depends: mbedtls, zlib
#
# Changes:
#  - Use tarball
#  - Don't use cmake (some minor hacking involved)
#
# Similarly we don't use libatomic, hence the -DHAVE_STDATOMIC_H=OFF

pkgname=libcurl
pkgver=8.16.0
pkgdesc="libcurl - your network transfer library"
url="https://curl.haxx.se/"
license=("complex")
source=(
	"https://curl.se/download/curl-${pkgver}.tar.xz https://github.com/curl/curl/releases/download/curl-${pkgver//./_}/curl-${pkgver}.tar.xz"
)
sha256sums=(
	'40c8cddbcb6cc6251c03dea423a472a6cea4037be654ba5cf5dec6eb2d22ff1d'
)

build() {
	cd "curl-${pkgver}"

	export INSTALL_DIR="${BLOCKSDSEXT}/libcurl"

	# Never pick up host libraries through pkg-config, only the sysroot
	export PKG_CONFIG_PATH=
	export PKG_CONFIG_LIBDIR="${SYSROOT}/lib/pkgconfig"

	ARCH_FLAGS="-march=armv5te -mcpu=arm946e-s+nofp -mtune=arm946e-s"

	./configure \
		--host=arm-none-eabi \
		--prefix=${INSTALL_DIR} \
		--disable-shared \
		--enable-static \
		--disable-docs \
		--disable-manual \
		--with-mbedtls=${BLOCKSDSEXT}/mbedtls \
		--with-zlib=${SYSROOT} \
		--without-libpsl \
		--disable-threaded-resolver \
		ac_cv_header_stdatomic_h=no \
		CC=${ARM_NONE_EABI_PATH}arm-none-eabi-gcc \
		CFLAGS="${ARCH_FLAGS} -O2 -ffunction-sections -fdata-sections" \
		CPPFLAGS="-D__NDS__ -D__BLOCKSDS__ -DARM9 -DSSIZE_MAX=2147483647 -I${BLOCKSDS}/libs/dswifi/include -I${BLOCKSDS}/libs/libnds/include" \
		LDFLAGS="${ARCH_FLAGS} -specs=${BLOCKSDS}/sys/crts/ds_arm9.specs -L${BLOCKSDS}/libs/dswifi/lib -L${BLOCKSDS}/libs/libnds/lib" \
		LIBS="-ldswifi9 -Wl,--start-group -lnds9 -lc -Wl,--end-group"

	# Only the library is needed, not the curl tool
	make -C lib -j`nproc`
}

package() {
	cd "curl-${pkgver}"

	make -C lib install
	make -C include install

	export INSTALL_DIR="${BLOCKSDSEXT}/libcurl"

	rm -rf ${INSTALL_DIR}/bin
	rm -rf ${INSTALL_DIR}/lib/pkgconfig
	rm -f ${INSTALL_DIR}/lib/libcurl.la

	cp COPYING ${INSTALL_DIR}
}
