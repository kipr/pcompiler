#!/bin/sh
set -eu
export LC_ALL=C

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

[ "$#" -ge 1 ] && [ "$#" -le 2 ] || fail "Usage: $0 PACKAGE.deb [TAG]"
package=$1
tag=${2:-}

[ "$(dpkg-deb -f "$package" Package)" = pcompiler ] || fail "Expected package name pcompiler"
[ "$(dpkg-deb -f "$package" Architecture)" = arm64 ] || fail "Expected package architecture arm64"
version=$(dpkg-deb -f "$package" Version)
[ -n "$version" ] || fail "Missing package version"
[ "${package##*/}" = "pcompiler_${version}_arm64.deb" ] || fail "Unexpected package filename: $package"
[ -z "$tag" ] || [ "$tag" = "v$version" ] || fail "Tag $tag does not match package version $version"

depends=$(dpkg-deb -f "$package" Depends)
# libqt6core6t64 comes only from dpkg-shlibdeps; libkar is listed in CMakeLists.txt.
printf '%s\n' "$depends" | grep -Eq '(^|, *)libqt6core6t64([[:space:],]|$)' ||
    fail "Expected a generated Qt 6 runtime dependency; got: $depends"
printf '%s\n' "$depends" | grep -Eq '(^|, *)libkar([[:space:],]|$)' ||
    fail "Expected a libkar dependency; got: $depends"

staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
dpkg-deb -x "$package" "$staging"
for binary in usr/local/lib/libpcompiler.so usr/local/bin/pco; do
    readelf -h "$staging/$binary" | grep -Eq 'Machine:[[:space:]]+AArch64$' ||
        fail "Expected an AArch64 ELF file at $binary"
done

printf 'Verified pcompiler %s (arm64); Depends: %s\n' "$version" "$depends"
