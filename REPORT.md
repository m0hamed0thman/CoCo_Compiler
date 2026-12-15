# Project report: Lexer (01) and Parser (02)

This report explains what was built, why, and how to write it yourself by hand.
Read it top to bottom once, then rewrite the two `.jj` files from the "order to
write it" sections without looking.

Files that matter:

| File | What it is |
|---|---|
| `01-lexer/Lexer.jj` | the lexer (the thing you hand in for part 01) |
| `02-parser/Parser.jj` | the parser (the thing you hand in for part 02) |
| `01-lexer/tests/` | 8 lexer tests with expected output |
| `02-parser/tests/` | the 7 course tests |
| `02-parser/extra-tests/` | 5 good + 9 bad files I added |

---

## 1. The big picture

```
 source code ──► LEXER ──► tokens ──► PARSER ──► "ok" or an error
 int x = 5;     cuts the   INT IDENT   checks the   + symbol table
                text up    ASSIGN ...  grammar
```

- The **lexer** answers: "what are the words?" It uses **regular expressions**.
- The **parser** answers: "are the words in a legal order?" It uses a **grammar**.
- **JavaCC** reads your `.jj` file and writes the Java code for you.

The three commands (the `run` scripts just do these):

```
java -cp ../javacc.jar javacc -OUTPUT_DIRECTORY=build Lexer.jj   # .jj -> .java
javac -d build build/*.java                                       # .java -> .class
java -cp build Lexer test.txt                                     # run it
```

Rules of JavaCC to remember (they explain most of the file):

1. **Longest match wins.** `<=` beats `<`. `whiles` beats `while`.
2. **On a tie, the rule written first wins.** So keywords go before `IDENTIFIER`.
3. Every token needs a **name** so the grammar can say `<NAME>`.

---

## 2. Part 01: the lexer (`Lexer.jj`)

### 2.1 Structure of the file

```
options { STATIC = false; }
PARSER_BEGIN(Lexer)  ... Java main() ...  PARSER_END(Lexer)
SKIP  { whitespace }
TOKEN { keywords }
TOKEN { identifiers }
TOKEN { numbers }
TOKEN { strings }
TOKEN { special characters }
TOKEN { operators }
TOKEN { comments }
```

### 2.2 The six blanks, and the regular expression for each

**1. SKIP: things thrown away**

```
SKIP : { " " | "\t" | "\n" | "\r" | "\f" }
```

**2. Keywords: one token each, with its own name**

```
TOKEN : { < INT: "int" > | < IF: "if" > | < CLASS: "class" > | ... }
```

I added: `private protected import package extends implements`. They were being
lexed as plain identifiers before, which was a bug, because the parser needs them.

**3. IDENTIFIER: a letter or `_`, then letters, digits or `_`**

```
< #LETTER: ["a"-"z","A"-"Z","_"] >
< #DIGIT:  ["0"-"9"] >
< IDENTIFIER: <LETTER> (<LETTER> | <DIGIT>)* >
```

`#` means "helper, never produced as a token by itself".

**4. NUMBER: digits, optional fraction, optional exponent**

```
< #EXPONENT: ["e","E"] (["+","-"])? (<DIGIT>)+ >
< NUMBER: (<DIGIT>)+ ( "." (<DIGIT>)+ )? ( <EXPONENT> )? >
```

Matches `42`, `3.14`, `6.02E+23`, `1e5`. Does not match `3.` or `.5`.

**5. STRING_LITERAL: quote, content, quote**

```
< STRING_LITERAL: "\"" ( ~["\"","\\","\n","\r"] | "\\" ~["\n","\r"] )* "\"" >
```

Inside: any character except `"`, `\` and a newline, **or** a backslash followed
by any one character (that is what allows `\"`). Because a newline is not
allowed, a string that is not closed is an error instead of eating the file.

**6. Operators and special characters**

Two-character operators (`++ -- += -= *= /= == != <= >= && ||`) and
one-character ones. You do not need to order them, because the longest match
wins automatically.

**Comments**

```
< SINGLE_LINE_COMMENT: "//" (~["\n","\r"])* >
< MULTI_LINE_COMMENT:  "/*" ( ~["*"] | ("*")+ ~["*","/"] )* ("*")+ "/" >
< UNCLOSED_COMMENT:    "/*" ( ~["*"] | ("*")+ ~["*","/"] )* ("*")* >
```

How to read the multi-line one: after `/*` take any run of (a non-star
character) or (some stars followed by a character that is not `*` or `/`).
Then finish with some stars and a `/`. That second part is what makes `**/`
end the comment correctly.

### 2.3 What I fixed or improved (and why)

| # | Problem found by testing | Fix |
|---|---|---|
| 1 | A `// comment` on the **last line with no newline** was lexed as `/` `/` and words, because the rule demanded a newline | the rule now stops before the newline: `"//" (~["\n","\r"])*` |
| 2 | **`/* x **/ b`**: the old pattern let `**/` pass as content, so the comment kept going and swallowed `b` | new pattern shown above |
| 3 | `private import package extends implements` were identifiers | added as keywords |
| 4 | One illegal character crashed the whole run | the `main` catches `TokenMgrError`, reports it, skips the bad character and continues |
| 5 | Illegal characters are **not consumed** by JavaCC, so catching the error alone loops forever (found by a test that ran out of memory) | `main` skips one character by hand when the message has no `after prefix` |
| 6 | An unclosed `/*` silently became `/` `*` and words | added `UNCLOSED_COMMENT`, reported as an error |
| 7 | Output had no positions | every line now prints `line:column` |
| 8 | Slow output | `String.format` replaced by `StringBuilder`: 2.4 million tokens went from **4.5 s to 1.0 s**, same output |

Honest note about "optimizing": the matching engine itself is already a fast
DFA that JavaCC generates. The real gains were in correctness (1 to 6) and in
the output code (8).

### 2.4 Order to write it by hand

1. `options`, `PARSER_BEGIN ... main ... PARSER_END`
2. `SKIP`
3. keywords
4. `#LETTER`, `#DIGIT`, `IDENTIFIER`
5. `NUMBER`
6. `STRING_LITERAL`
7. special characters, then operators
8. comments

After each one, add a line to `test.txt` and run.

---

## 3. Part 02: the parser (`Parser.jj`)

### 3.1 Step 0: the tokens

Copy from the lexer: `IDENTIFIER`, `NUMBER`, `STRING_LITERAL` (with `#LETTER`
and `#DIGIT`). Then add every keyword, special character and operator **each
with its own name**, because rules use `<CLASS>`, `<LEFT_PAREN>`, and so on.

Two differences from the lexer:

- Comments are `SPECIAL_TOKEN`, not `TOKEN`. A special token is invisible to the
  grammar (so `x = /* hi */ 5;` still parses), but the symbol table can still
  see it.
- Keep the template's `COMMON_TOKEN_ACTION` and `SymbolTable`. **Do not change
  them.** The symbol table works from the tokens, which is why it prints even
  though you never wrote code for it.

### 3.2 How to read a grammar rule

```
void Foo() : {}
{
    A() B()          // A then B
  | C()              // or C
    ( D() )*         // zero or more D
    ( D() )+         // one or more D
    [ D() ]          // optional D
    <NAME>           // a token
}
```

### 3.3 The grammar, all of it

```
CompilationUnit -> [Package] Import* ( ClassDecl | Statement )* EOF

Package   -> package QualifiedName ;
Import    -> import QualifiedName [ . * ] ;
QualifiedName -> IDENT ( . IDENT )*

Type       -> int | float | String | IDENT
ReturnType -> Type | void

Statement -> Declaration ;          Declaration -> Type IDENT [ = Expression ]
           | SimpleAssignment ;     SimpleAssignment -> IDENT ( = | += | -= | *= | /= ) Expression
                                                      | IDENT ++ | IDENT --
           | CallStatement ;        CallStatement -> QualifiedName Arguments
           | Print ;                Print -> System.out.println ( Expression )
           | ;
           | If | While | For | DoWhile | Return | Block

Block   -> { Statement* }
If      -> if ( Expression ) Statement [ else Statement ]
While   -> while ( Expression ) Statement
DoWhile -> do Statement while ( Expression ) ;
For     -> for ( [Declaration | SimpleAssignment] ; [Expression] ; [SimpleAssignment] ) Statement
Return  -> return [Expression] ;

Expression -> Additive [ (< | > | <= | >= | == | !=) Additive ]
Additive   -> Term     ( (+ | -) Term )*
Term       -> Factor   ( (* | /) Factor )*
Factor     -> - Factor | Primary
Primary    -> NUMBER | STRING | QualifiedName [Arguments] | ( Expression ) | new Type Arguments
Arguments  -> ( [ Expression ( , Expression )* ] )

ClassDecl -> Modifiers class IDENT [extends IDENT] [implements IDENT (, IDENT)*] { Member* }
Member    -> Method | Field
Field     -> Modifiers Type IDENT [ = Expression ] ;
Method    -> Modifiers ReturnType IDENT ( [Param (, Param)*] ) Block
Param     -> Type IDENT
Modifiers -> ( public | private | protected | static )*
```

### 3.4 The three ideas that matter most

**A. Precedence = one rule per level.** `1 + 2 * 3`:

```
Expression -> Additive -> Term ( 1 ) then  + Term( 2 * 3 )
```

`Term` is *below* `Additive`, so `*` is grabbed first. That is the whole trick.
The lower in the chain, the tighter it binds. Comparison is the loosest, then
`+ -`, then `* /`, then unary minus, then numbers and parentheses.

**B. LOOKAHEAD: when two choices start with the same token.**
JavaCC looks at **one** token by default. Three places need more:

| Where | Problem | Fix |
|---|---|---|
| `Statement` | `int x`, `Scanner sc` (declaration) and `x = 7` (assignment) all start with an identifier | `LOOKAHEAD(2)`: the second token tells them apart (`IDENT IDENT` vs `IDENT =`) |
| `Member` | field and method both start `Modifiers Type IDENT` | `LOOKAHEAD( Modifiers() ReturnType() <IDENTIFIER> <LEFT_PAREN> )`: a lookahead given as a **grammar**, not a number. If a `(` comes after the name, it is a method |
| `QualifiedName`, import | after `.` could come a name or `*`, and `*` is also multiplication | `LOOKAHEAD(2)` on the loop: continue only if the tokens are `. IDENT` |

Also: `[ LOOKAHEAD(1) <ELSE> Statement() ]` removes the "dangling else" warning.
`else` always attaches to the nearest `if`.

**C. `<EOF>`.** `CompilationUnit` ends with `<EOF>`. Without it the parser stops
at the first thing it does not understand and still says "successful". Test
`extra-tests/bad/23-extra-brace.txt` proves this works.

### 3.5 What I added beyond the course questions

`package`, `extends`/`implements`, `CallStatement` (`sc.close();`), the empty
statement `;`, compound assignments, `new`, qualified names in expressions, an
empty `for (;;)`.

### 3.6 Order to write it by hand

1. Step 0 tokens, then run: you should see `Parsing successful!`
2. Q1: `Declaration`, `SimpleAssignment`, `Print`, `Statement`, loop in `CompilationUnit`
3. Q2: `Expression` down to `Primary`
4. Q3: `Block`, `If`, `While`, `DoWhile`, `For`, `Return`
5. Q4: `Modifiers`, `ClassDecl`, `Member`, `Field`, `Method`, `Param`
6. Q5: `ImportDecl` and `QualifiedName`

Run `run-tests.sh` after every step. A test only means "accepted"; it does not
prove the grammar is right. Never ignore a `Choice conflict` message.

---

## 4. Testing: what was run and the result

| Suite | How to run | Result |
|---|---|---|
| Course parser tests `02-parser/tests/00..06` | `bash run-tests.sh` in `02-parser` | 7 of 7 ok |
| Extra parser tests, 5 good + 9 bad | `bash run-extra.sh` in `02-parser` | 14 of 14 ok |
| Lexer tests `01-lexer/tests/01..08` | `bash run-tests.sh` in `01-lexer` | 8 of 8 ok |
| Original `01-lexer/test.txt` | `bash run.sh` | tokens correct; the last two lines are a deliberate unclosed string, reported as 1 error |
| Speed, 11.6 MB, 2.4 million tokens | `java -cp build Lexer big.txt` | 1.0 s (was 4.5 s) |

The bad parser files are each rejected for the **right reason** (missing
expression, missing `;`, missing `)`, extra `}`, broken method, `import a.b.;`,
illegal `@`, unclosed string, a lonely `else`).

The lexer `tests/*.expected` files were generated by the program and then read
by me line by line; they are checked-in "golden" outputs, so if you change a rule
and an expected file changes, you see it. To regenerate: `bash run-tests.sh --update`.

---

## 5. Known limits (so nothing surprises you)

- The parser has no `&&`, `||`, `!`, `true`/`false`, `double`/`char`/`boolean`, or arrays.
  The lexer knows them, but the template's symbol table only knows the
  template's keyword and operator lists, and it is marked "do not change".
  Adding them to the grammar would make them vanish from the printed table.
- The lexer does not handle `.5`, `3.`, hex numbers or char literals `'a'`.
- A single illegal character as the very last character of a file is reported as
  `Encountered: <EOF>`, which is a JavaCC wording quirk. It is still counted as one error.
- The parser stops at the first error (that is what the template's `main` does).
- On Linux the `.sh` files are not executable; run them with `bash file.sh`.
