#!/bin/sh
cd "$(dirname "$0")" || exit 1
rm -rf build && mkdir build
java -cp ../javacc.jar javacc -OUTPUT_DIRECTORY=build Parser.jj > /dev/null || {
  echo "javacc refused Parser.jj . run ./run.sh to read the error."; exit 1; }
javac -nowarn -d build build/*.java || {
  echo "javac refused the generated code . run ./run.sh to read the error."; exit 1; }
echo
echo "  =========================================="
echo "   tests"
echo "  =========================================="
echo
for f in tests/*.txt; do
  if java -cp build Parser "$f" > /dev/null 2>&1
    then echo "   [  ok  ]  $(basename "$f")"
    else echo "   [ fail ]  $(basename "$f")"
  fi
done
echo
echo "  a file fails until you finish its question."
echo
