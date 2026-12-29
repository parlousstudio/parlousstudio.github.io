#!/bin/bash
# Builds the one part of FFmpeg this app needs: reading .mov/.mp4 and decoding HEVC with both eyes (LGPL 2.1 or later, nothing GPL).
# On the Quest it stays in libraries of its own, as the licence asks. usage: third/ffmpeg.sh quest|mac|mac-a|mac-t   -> build/ffmpeg/WHICH
set -euo pipefail
cd "$(dirname "$0")/.."; HERE=$PWD; WHICH=$1; TO=$HERE/build/ffmpeg/$WHICH; O=$(mktemp -d); trap 'rm -rf "$O"' EXIT
echo "05ee0b03119b45c0bdb4df654b96802e909e0a752f72e4fe3794f487229e5a41  third/ffmpeg/ffmpeg-8.0.1.tar.xz" | shasum -a 256 -c - >/dev/null
tar xf third/ffmpeg/ffmpeg-8.0.1.tar.xz -C "$O"; cd "$O/ffmpeg-8.0.1"
ONLY="--disable-everything --disable-autodetect --disable-programs --disable-doc --disable-network --disable-avdevice --disable-avfilter --disable-swscale --disable-swresample --disable-debug --enable-pic --enable-decoder=hevc --enable-parser=hevc --enable-demuxer=mov --enable-protocol=file --prefix=$TO"
case $WHICH in
quest) B=$(ls -d "$HERE"/tools/sdk/ndk/*/toolchains/llvm/prebuilt/darwin-x86_64/bin); C="$B/clang --target=aarch64-linux-android32"
  ./configure $ONLY --target-os=android --arch=aarch64 --enable-cross-compile --cc="$C" --cxx="$B/clang++ --target=aarch64-linux-android32" --ld="$C" --ar="$B/llvm-ar" --nm="$B/llvm-nm" --ranlib="$B/llvm-ranlib" --strip="$B/llvm-strip" --host-cc=clang --enable-shared --disable-static --extra-ldflags="-Wl,-z,max-page-size=16384 -Wl,--gc-sections" --extra-cflags="-ffunction-sections" ;;
mac) ./configure $ONLY --cc=clang ;;
mac-a) ./configure $ONLY --cc=clang --disable-asm --extra-cflags="-fsanitize=address,undefined -fno-sanitize=shift,signed-integer-overflow,alignment,function,pointer-overflow,bounds" --extra-ldflags="-fsanitize=address,undefined" ;;
mac-t) ./configure $ONLY --cc=clang --extra-cflags="-fsanitize=thread" --extra-ldflags="-fsanitize=thread" ;;
esac > log.txt 2>&1 || { tail -20 log.txt; exit 1; }
grep -E "^License" log.txt
make -j${JOBS:-4} >> log.txt 2>&1 || { tail -30 log.txt; exit 1; }
make install >> log.txt 2>&1
