#!/bin/sh
# runs extra-tests/good (must pass) and extra-tests/bad (must be rejected)
cd "$(dirname "$0")" || exit 1
rm -rf build && mkdir build
java -cp ../javacc.jar javacc -OUTPUT_DIRECTORY=build Parser.jj > build/javacc.log 2>&1 || { cat build/javacc.log; exit 1; }
grep -iE "warning|conflict" build/javacc.log && echo "  (javacc warnings above)"
javac -nowarn -d build build/*.java || exit 1
bad=0
echo "  good files, must be accepted:"
for f in extra-tests/good/*.txt; do
  if java -cp build Parser "$f" > /dev/null 2>&1; then echo "   [  ok  ]  $(basename "$f")"; else echo "   [ FAIL ]  $(basename "$f")"; bad=1; fi
done
echo "  bad files, must be rejected:"
for f in extra-tests/bad/*.txt; do
  if java -cp build Parser "$f" > /dev/null 2>&1; then echo "   [ FAIL ]  $(basename "$f") was accepted"; bad=1; else echo "   [  ok  ]  $(basename "$f")"; fi
done
exit $bad
