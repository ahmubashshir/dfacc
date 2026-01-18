/* Tokens */
%option c++
%option noyywrap
%option debug
%option yyclass="Lexer"
%option yylineno


%{
#include <iostream>
#include <regex>
#include <sstream>

#include "ast.h"
#include "system.tab.hh"

#undef YY_DECL
#define YY_DECL  template<> parser::symbol_type Lexer<parser::symbol_type>::yynlex ()
#define YY_USER_ACTION loc.step(); loc.columns(yyleng);

using parser = yy::parser;
using namespace std;
static yy::location loc;
%}
spc   [[:blank:]]
brk   [[:blank:]]*
chr   [[:alnum:]]
byte  @([[:xdigit:]]{0,2}|@)
name  [[:alpha:]][[:alnum:]]+
state [qQ][[:alnum:]]+
nl    [\n\r]

%%

"in"            return parser::make_INIT(loc);
"dfa"           return parser::make_DFA(loc);
"set"           return parser::make_SET(loc);
"->"            return parser::make_NEXT(loc);
"("             return parser::make_RPREN(loc);
")"             return parser::make_LPREN(loc);
"{"             return parser::make_RCURL(loc);
"}"             return parser::make_LCURL(loc);
";"             return parser::make_TERM(loc);
"="             return parser::make_ASSIGN(loc);
"+"             return parser::make_UNION(loc);
"*"             return parser::make_INTERSECT(loc);
"or"            return parser::make_UNION(loc);
"and"           return parser::make_INTERSECT(loc);
"union"         return parser::make_UNION(loc);
"intersection"  return parser::make_INTERSECT(loc);


{spc}			return parser::make_BRK(loc);
{brk}           ;
{byte}          return parser::make_BYTE(yytext, loc);
{chr}           return parser::make_CHR(yytext[0], loc);
{state}         return parser::make_state_name(yytext, loc);
{name}          return parser::make_ident_name(yytext, loc);
{nl}            loc.lines();
. 				{ /* everything else */ }

<<EOF>>         return parser::make_YYEOF(loc);
%%
