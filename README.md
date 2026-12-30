# MuLex — Compiler Construction Project Phase 1

Student: Muhammad Usman | Roll: L1F23BSCS0005

## Personalization
- Last three roll-number digits: 005 -> A=0+0+5=5
- First name: Muhammad -> N=8 alphabetic characters, V=3 vowels (u,a,a)
- A mod 3=2: identifiers begin `Mu` and include at least one underscore
- A mod 4=1: decimal integers and scientific notation
- N mod 5+1 = 4: minimum four decoded characters in strings
- V odd: custom comment `@@`

## Token specification
- Identifier: `Mu[A-Za-z0-9]*_[A-Za-z0-9_]*`
- Decimal: `[0-9]+`
- Scientific: `[0-9]+(\.[0-9]+)?[eE][+-]?[0-9]+`
- Keywords (16): func, let, if, else, while, for, return, print, agar, warna, dohrao, likho, muhammad$, muhammad@, roll005, usman#
- Operators (5): +, >=, :=, &&, <=>
- Punctuations: ( ) { } ; ,
- Comments: `//` and `@@` until end of line
- Boolean literals: `haan$`, `nahin$`
- Constants: `MAX@`, `PI#`
- String: double-quoted, supports `\n`, `\t`, `\"`, `\\`, minimum four decoded characters; regex implemented as a Flex start state for meaningful diagnostics
- Character: one ordinary character or recognized escape in single quotes

## Build and run
On Ubuntu/WSL:
```bash
sudo apt update && sudo apt install -y flex gcc
flex -o lex.yy.c scanner.l
gcc -o mulex lex.yy.c
./mulex valid_test.txt
# Save outputs before next run; they get overwritten!
mkdir -p valid_output && cp tokens.txt errors.txt summary.txt valid_output/
./mulex invalid_test.txt
mkdir -p invalid_output && cp tokens.txt errors.txt summary.txt invalid_output/
```

**Important**: `scanner.l` is genuine Flex source, not a hand-written scanner. It has not yet been compiled or executed here because Flex is not installed in the authoring environment. Verify with the commands above.

## Remaining deliverables
- Generate output files by running the Flex scanner on both inputs
- Add identifier and scientific-number FA diagrams matching regex rules
- Capture actual terminal/output screenshots after running
- Export final documentation PDF and record <=6 minute demo

## Design notes
- Assignment counts 5 operators and 16 keywords exactly.
- Keyword/boolean/constant patterns are ordered before identifiers.
- Flex maximal-munch chooses longest matching pattern; matching tie picks earlier rule.
- Malformed number patterns consume incorrect lexemes as one error when possible.
- The test mini-language illustrates vocabulary; Phase 1 is a lexical analyzer, not a parser/interpreter.
