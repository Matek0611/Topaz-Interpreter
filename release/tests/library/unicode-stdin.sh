#!/bin/sh
TOPAZ=${TOPAZ:-"$(dirname "$0")/../../bin/topaz"}
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
printf 'PrintLine(ScanLine());\n' > "$DIR/line.tpz"
printf 'var A := Scan();\nvar B := Scan();\nPrintLine(A, B);\n' > "$DIR/char.tpz"
FAILED=0

check() {
  actual=$(printf "$2" | LC_ALL=$LOCALE "$TOPAZ" "$DIR/$1" | od -An -tx1 -v | tr -d ' \n')
  if [ "$actual" != "$3" ]; then
    echo "FAIL $LOCALE $1: $actual <> $3"
    FAILED=1
  fi
}

for LOCALE in C C.UTF-8; do
  check line.tpz '\305\201\360\237\230\200\n' c581f09f98800a
  check line.tpz 'A\304\212\356\200\200\357\277\277\360\220\200\200\364\217\277\277\r\n' 41c48aee8080efbfbff0908080f48fbfbf0a
  check line.tpz '\360\237\230\200' f09f98800a
  check line.tpz '\360\237A\355\240\200\n' efbfbd41efbfbdefbfbdefbfbd0a
  check char.tpz '\360\237\230\200' f09f98800a
done

[ $FAILED = 0 ] && echo "unicode-stdin: OK"
exit $FAILED
