dfa-gen
=======

Small DFA definition and parser generator using Bison/Flex and a simple DSL for DFA specifications.

Quick start
-----------

Dependencies: bison, flex, and a C++20 compiler (g++).

Build and docs:
- Build binary and docs: make (default target builds binary and runs doc)
- Generate only docs: make doc
- Clean build and docs: make clean

Files of interest
-----------------
- dfa.dfa, expr.dfa, test.dfa  — example DFA specification files (DSL).
- src/                        — implementation (Bison/Flex grammars, AST, utilities).
- Makefile                    — build rules; doc target generates doc/system.* outputs.

Usage
-----
After building, the binary is produced at obj/dfac (see Makefile BINARY). Run:

  obj/dfac <input-file.dfa>

The doc/ directory contains generated artifacts from Bison when running `make doc`, including system.html, system.gv, system.xml, and system.report.

License
-------
No license specified. Please add a LICENSE file if you intend to publish this project.
