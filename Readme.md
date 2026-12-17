# pcompiler (Precedence Compiler)

pcompiler is an automatic source code compiler.
Given a set of input files, pcompiler will attempt to create an executable out of them.

pcompiler is not robust enough to compile large or complex projects, but is extremely simple to use.

# Requirements

* Qt >= 6.0
* CMake >= 3.20
* libkar >= 1.0.1 (only for the command line pcompiler tool)

# Building

## Cross-compile to the Wombat (Raspberry Pi 3b+)

Local build, tested on Debian 13:

```bash
sudo dpkg --add-architecture arm64
# KIPR's apt repo (apt.kipr.dev), for libkar
sudo install -Dm644 apt/kipr-archive-keyring.gpg /etc/apt/keyrings/kipr-archive-keyring.gpg
sudo install -Dm644 apt/kipr.sources /etc/apt/sources.list.d/kipr.sources
sudo apt update
sudo apt install make cmake dpkg-dev gcc-aarch64-linux-gnu g++-aarch64-linux-gnu qt6-base-dev:arm64 libkar:arm64
cmake -Bbuild -DCMAKE_TOOLCHAIN_FILE=toolchain/aarch64-linux-gnu.cmake .
cmake --build build -j "$(nproc)"
cd build && DEB_HOST_ARCH=arm64 cpack -G DEB   # builds pcompiler_<version>_arm64.deb
```

Build in the devcontainer: see [.devcontainer/README.md](.devcontainer/README.md).

Build with Docker (the same commands CI runs; the package lands in `build/deb`):

```bash
docker build --target builder -t pcompiler-builder .
docker run --rm --user "$(id -u):$(id -g)" --mount "type=bind,source=$PWD,target=/src" \
  --workdir /src pcompiler-builder sh -ec '
    cmake -S . -B build/ci -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_TOOLCHAIN_FILE=toolchain/aarch64-linux-gnu.cmake
    cmake --build build/ci --parallel
    DEB_HOST_ARCH=arm64 cpack -G DEB --config build/ci/CPackConfig.cmake -B build/deb
  '
```

## Debian releases for Wombat

The [Debian package workflow](.github/workflows/debian-package.yml) runs on
pull requests and pushes to `master`. It builds the `arm64` `.deb`, uploads it
as a workflow artifact, and tests installing and running it on Debian 13 arm64.
Pushing a `v`-prefixed tag also publishes that tested package to GitHub
Releases, provided the tag matches the version inside the package.

To release, bump the version in `CMakeLists.txt` and merge it into `master`.
The workflow only creates new releases; it will not overwrite an existing one.
After CI passes, tag the merged commit and push the tag (example for `1.0.2`):

```bash
git switch master
git pull --ff-only
git tag -a v1.0.2 -m 'Release 1.0.2'
git push origin v1.0.2
```

# Old instructions

## OS X and Linux

```bash
	#Generate Library
	cd pcompiler
	mkdir build
	cd build
	cmake .. or cmake -Ddocker_cross=ON .. (docker cross compiling option)
	make
	make install

	#Install Generated Library
	cd .. #pcompiler root directory
	sudo cp lib/libpcompiler.so /usr/lib
```

## Windows

Prerequisite: The binaries/includes/libraries are installed into `<dir>\prefix`

1. Clone this repository into `<dir>\pcompiler`.
2. Configure it and generate the makefiles with cmake. Set the build directory to `<dir>\pcompiler\build`.
3. Open `<dir>\pcompiler\build\pcompiler.sln` with Visual Studio
4. Build the `INSTALL` project

The binaries/includes/libraries are installed into `<dir>\prefix`

# Authors

* Braden McDorman
* Nafis Zaman
* Erin Harrington

# License

pcompiler is released under the terms of the GPLv3 license. For more information, see the LICENSE file in the root of this project.
