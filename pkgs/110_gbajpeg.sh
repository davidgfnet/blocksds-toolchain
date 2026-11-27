# Based on blocksds-gbajpeg PKGBUILD by asie and AntonioND

pkgname=gbajpeg
# Date when this version of the package was released
pkgver=20241201
pkgdesc="Lightweight GBA/NDS-optimized JPEG decoder"
url="https://codeberg.org/blocksds/gbajpeg"
license=("PD")
source=(
	"gbajpeg::git+https://codeberg.org/blocksds/gbajpeg#commit=2c2133fabe9c"
)
sha256sums=('SKIP')

build() {
	cd gbajpeg

	make -j`nproc`
}

package() {
	cd gbajpeg

	make -j`nproc` install
}
