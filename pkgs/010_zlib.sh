# Based on Wonderful toolchain toolchain-gcc-arm-none-eabi-zlib
# (templates/zlib.PKGBUILD) by Adrian "asie" Siekierka.
# Also builds minizip (contrib/minizip in the zlib sources).

pkgname=zlib
pkgver=1.4
url="https://zlib.net/"
license=("zlib" "Info-ZIP")
source=(
	"https://zlib.net/zlib-$pkgver.tar.gz https://zlib.net/fossils/zlib-$pkgver.tar.gz https://github.com/madler/zlib/releases/download/v$pkgver/zlib-$pkgver.tar.gz"
)
sha256sums=(
	'02dd159783677a749c04adbdd02b55b8a2bcc7e054f51b76b549199a916ad584'
)

prepare() {
	cd zlib-$pkgver
	sed -i -e "s/ -fPIC//g" configure
}

build() {
	cd zlib-$pkgver
	CHOST=arm-none-eabi ./configure --static --prefix="$SYSROOT"
	make libz.a

	# minizip has no usable build system here (autotools/cmake only), just
	# build the library. There is no fopen64() and friends, use fopen() etc.
	cd contrib/minizip
	for f in ioapi unzip zip mztools; do
		${ARM_NONE_EABI_PATH}arm-none-eabi-gcc -c $f.c -o $f.o -I../.. \
			-O2 -ffunction-sections -fdata-sections -DMINIZIP_FOPEN_NO_64
	done
	${ARM_NONE_EABI_PATH}arm-none-eabi-ar rcs libminizip.a ioapi.o unzip.o zip.o mztools.o
}

package() {
	cd zlib-$pkgver
	make -j1 install

	# Same layout as the upstream minizip install (include/minizip/)
	cd contrib/minizip
	mkdir -p "$SYSROOT/include/minizip"
	cp crypt.h ints.h ioapi.h mztools.h unzip.h zip.h "$SYSROOT/include/minizip"
	cp libminizip.a "$SYSROOT/lib"
}
