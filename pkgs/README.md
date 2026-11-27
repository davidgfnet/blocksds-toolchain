# Extra packages

Each `NNN_name.sh` file describes one extra library (or data package) that is
built and installed into the toolchain after the SDK itself. They are adapted
from the BlocksDS packages repo (https://codeberg.org/blocksds/packages) and
Wonderful toolchain PKGBUILDs, so we try to keep a PKGBUILD-like layout:

- `pkgname`, `pkgver`: name and version.
- `source=()`: list of sources. Each entry is either:
  - one or more space separated mirror URLs of a tarball, or
  - `name::git+URL#commit=REV` / `name::git+URL#tag=REV`, a git checkout
    (with submodules) that is archived as `download/name-REV.tar.xz` and
    extracted as `$srcdir/name`.
- `sha256sums=()`: one entry per source (`SKIP` for git sources).
- `prepare()` (optional), `build()` and `package()`: run in this order, each of
  them starting at `$srcdir`, where all sources are extracted.
- Dependencies are documented as a `# depends:` comment. For simplicity
  packages are built using the sorted filename order, so dependencies must be 
  manually resolved by placing the package in an appropriate position.

Place any patches under `patches/` (exported as `$patchdir`).

Variables available to the build functions:

- `$srcdir`: build directory of the package (`build/pkgs/NNN_name`).
- `$patchdir`: `pkgs/patches` directory.
- `$TOOLCHAIN_PATH`: root of the toolchain being built.
- `$SYSROOT`: toolchain sysroot (`$TOOLCHAIN_PATH/arm-none-eabi`).
- `$BLOCKSDS`: installed SDK (`$TOOLCHAIN_PATH/blocksds`).
- `$BLOCKSDSEXT`: install location of extra libs (`$BLOCKSDS/external`).
- `$BLOCKSDS_SRCDIR`: extracted SDK sources (for the docs package).
- `$ARM_NONE_EABI_PATH`: toolchain `bin/` directory (with trailing slash).
- `$WONDERFUL_TOOLCHAIN`: set to `$TOOLCHAIN_PATH`, only because
  `BlocksDS.cmake` refuses to run without it.

`./run.sh download` still fetches all required sources, as usual.


