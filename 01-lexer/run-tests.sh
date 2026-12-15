#!/bin/sh
# builds the lexer, runs every tests/NN-*.txt, compares with tests/NN-*.expected
# usage: ./run-tests.sh          check
#        ./run-tests.sh --update  rewrite the .expected files (check them by eye!)
cd "$(dirname "$0")" || exit 1
rm -rf build && mkdir build
java -cp ../javacc.jar javacc -OUTPUT_DIRECTORY=build Lexer.jj > build/javacc.log 2>&1 || { cat build/javacc.log; exit 1; }
javac -nowarn -d build build/*.java || exit 1
fail=0
for f in tests/*.txt; do
  exp="${f%.txt}.expected"
  java -cp build Lexer "$f" > build/out.txt 2>&1
  if [ "$1" = "--update" ]; then cp build/out.txt "$exp"; echo "   [ wrote ]  $(basename "$exp")"; continue; fi
  if cmp -s build/out.txt "$exp"; then echo "   [  ok  ]  $(basename "$f")"; else echo "   [ FAIL ]  $(basename "$f")"; diff build/out.txt "$exp" | head -5; fail=1; fi
done
exit $fail
