# Based on Wonderful toolchain toolchain-gcc-arm-none-eabi-zlib
# (templates/zlib.PKGBUILD) by Adrian "asie" Siekierka.

pkgname=zlib
pkgver=1.4
url="https://zlib.net/"
license=("zlib")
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
}

package() {
	cd zlib-$pkgver
	make -j1 install
}
