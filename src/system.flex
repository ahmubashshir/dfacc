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

#include "system.tab.hh"
#include "location.h"

#undef YY_DECL
# define YY_DECL  template<> parser::symbol_type Lexer<parser::symbol_type>::yynlex ()

using parser = yy::parser;
using namespace std;
static parser::symbol_type make_CHR(const std::string& chrs);

%}

brk   [[:blank:]]+
chr   [[:alnum:]]|'\\x[[:xdigit:]]{2}'
name  [[:alpha:]][[:alnum:]]+
state [qQ][[:alnum:]]+
%%

"in"            return parser::make_INIT();
"dfa"           return parser::make_DFA();
"set"           return parser::make_SET();
"->"            return parser::make_NEXT();
"("             return parser::make_RPREN();
")"             return parser::make_LPREN();
"{"             return parser::make_RCURL();
"}"             return parser::make_LCURL();
";"             return parser::make_TERM();

{brk}			return parser::make_BRK();
{chr}           return make_CHR(yytext);
{state}         return parser::make_state_name(yytext);
{name}          return parser::make_ident_name(yytext);

[\n\r]          { /* newlines */ }
. 				{ /* everything else */ }

%%

parser::symbol_type make_CHR(const std::string& chrs)
{
	switch(chrs.length()) {
	case 1: return parser::make_CHR(chrs[0]);
	default:
		std::regex regex(R"('\\\\x([[:xdigit:]]{2})')");
		std::smatch match;

		std::regex_match(chrs, match, regex);

		unsigned int value;
		std::stringstream ss;
		ss << std::hex << match[1].str();
		ss >> value;

		return parser::make_CHR(static_cast<char>(value));
	}
}
