# Based on blocksds-mbedtls PKGBUILD by Antonio Niño Díaz.

pkgname=mbedtls
pkgver=3.6.4
pkgdesc="C library that implements cryptographic primitives, X.509 certificate manipulation and the SSL/TLS and DTLS protocols."
url="https://github.com/Mbed-TLS/mbedtls"
license=("MIT")
source=(
	"https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-${pkgver}/mbedtls-${pkgver}-easy-make-lib.tar.bz2"
)
sha256sums=(
	'40d83e4040c3e548a61f6ac19b697b0380149abafd6923196a70b6067b543261'
)

build() {
	cd "mbedtls-${pkgver}"

	patch -p1 < "${patchdir}/mbedtls-${pkgver}.patch"

	make lib -j`nproc` \
		CC=${ARM_NONE_EABI_PATH}/arm-none-eabi-gcc AR=${ARM_NONE_EABI_PATH}/arm-none-eabi-ar \
		CFLAGS="-O2 -I${BLOCKSDS}/libs/libnds/include/ -I${BLOCKSDS}/libs/dswifi/include/ -D__unix__"
}

package() {
	cd "mbedtls-$pkgver"

	INSTALLDIR=${BLOCKSDSEXT}/mbedtls

	mkdir -p ${INSTALLDIR}/include
	cp -r include/mbedtls ${INSTALLDIR}/include
	cp -r include/psa ${INSTALLDIR}/include

	mkdir -p ${INSTALLDIR}/lib
	cp library/*.a ${INSTALLDIR}/lib

	cp LICENSE ${INSTALLDIR}
}
