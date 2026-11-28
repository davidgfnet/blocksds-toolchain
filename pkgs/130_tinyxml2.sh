pkgname=tinyxml2
pkgver=11.0.0
pkgdesc="Simple, small, efficient C++ XML parser"
url="https://github.com/leethomason/tinyxml2"
license=("Zlib")
source=(
	"https://github.com/leethomason/tinyxml2/archive/$pkgver/tinyxml2-$pkgver.tar.gz"
)
sha256sums=(
	'5556deb5081fb246ee92afae73efd943c889cef0cafea92b0b82422d6a18f289'
)

build() {
	cd tinyxml2-$pkgver

	# Only the library, "make install" would also build the xmltest program
	make staticlib \
		CXX=${ARM_NONE_EABI_PATH}arm-none-eabi-g++ \
		AR=${ARM_NONE_EABI_PATH}arm-none-eabi-ar \
		RANLIB=${ARM_NONE_EABI_PATH}arm-none-eabi-ranlib \
		CXXFLAGS="-mthumb -O2 -ffunction-sections -fdata-sections"
}

package() {
	cd tinyxml2-$pkgver

	mkdir -p "$BLOCKSDSEXT/tinyxml2/include" "$BLOCKSDSEXT/tinyxml2/lib"
	cp tinyxml2.h "$BLOCKSDSEXT/tinyxml2/include"
	cp libtinyxml2.a "$BLOCKSDSEXT/tinyxml2/lib"
	cp LICENSE.txt "$BLOCKSDSEXT/tinyxml2"
}
