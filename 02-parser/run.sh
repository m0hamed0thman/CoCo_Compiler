#!/usr/bin/env bash
# macOS / Linux. On Windows use run.bat
cd "$(dirname "$0")" || exit 1
JJ="${1:-Parser.jj}"
IN="${2:-tests/00-declaration.txt}"
rm -rf build && mkdir build
set -x
java -cp ../javacc.jar javacc -OUTPUT_DIRECTORY=build "$JJ" || { set +x; echo; echo "  javacc stopped . fix the error above and run again ."; exit 1; }
javac -d build build/*.java || { set +x; echo; echo "  javac stopped . fix the error above and run again ."; exit 1; }
java -cp build Parser "$IN"
