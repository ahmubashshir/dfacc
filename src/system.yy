/* parser.yy (Bison file) */
/* vim: ft=yacc: */

%language "c++"
%require "3.2"
%skeleton "lalr1.cc"
%define api.token.constructor
%define api.value.type variant

%define parse.error detailed
%define parse.trace true
%define parse.lac full

%locations
%define api.namespace {yy}
%define api.location.file none

%code requires // *.hh
{
#include "lexer.h"
#include "util.h"
#include "ast.h"
#include <set>

namespace yy {
	class location;
}
using map      = std::map<char, std::pair<yy::location, std::string>>;
using str      = std::string;
using decl     = AST::DFA::State;
using DFADef   = AST::DFA::def;
using DFARules = std::map<AST::DFA::State, map>;
using DFASet   = AST::DFA::Set;
using DFARule  = std::pair<AST::DFA::State, map>;
using DFAOper  = AST::DFA::op;
using DFA      = AST::DFA::dfa;
// AST::DFA::Transition
}

%{
#define PARSER_SOURCE
#include "lexer.h"
#include "ast.h"
#include <format>
#define yylex lexer.yynlex

static AST::ast ast;
__attribute__((always_inline)) static inline char xdigit(char c)  {
	if(std::isdigit(c)) return c - '0';
	else if(std::isxdigit(c)) return std::tolower(c) - 'a' + 10;
	else return 0;
}

%}

%start source;
%parse-param {Lexer<symbol_type> &lexer}
%token
	CHR "char"
	BRK  "space or new line"
	BYTE "byte specification"
	ident_name "identifier"
	state_name "state"
%token
  DFA       "dfa"
  SET       "set"
  INIT      "in"
  NEXT      "->"
  RPREN     "("
  LPREN     ")"
  RCURL     "{"
  LCURL     "}"
  TERM      ";"
  ASSIGN    "="
  UNION     "+"
  INTERSECT "*"
;

%type<decl> reject_state accept_state state
%type<str> name state_name ident_name init_state dfaname BYTE
%type<map> simple_rule complex_rule rule_sequence rules
%type<char> CHR chr
%type<DFADef> dfabody
%type<DFAOper> dfaexpr dfaunion dfaintersect
%type<DFASet> chrs dfa_set
%type<DFARule> statedef
%type<DFARules> statemap
%type<DFA>      dfadef

%%

// Grammar Rules
CNT
: %empty
| BRK
;

startblock
: "{"
;

endblock
: "}"
;

optterm
: ";"
| %empty
;

chr
: CHR { $$ = $1; }
| BYTE {
	switch($1.length()) {
		case 2: $$ = '@'; break;
		case 3: $$ = (xdigit($1[1]) << 4) | xdigit($1[2]); break;
		default: throw syntax_error(location(), std::format("invalid byte specification: '{}'", $1));
	}
}
;

chrs
: chr {	$$.insert($1); }
| chrs BRK chr {
	$1.insert($3);
	$$ = $1;
}
;

name
: ident_name
| state_name
;

reject_state
: state_name { $$ = {$1, AST::REJECT}; }
;

accept_state
: "(" reject_state ")" {
	$$ = $2;
	$$.second = AST::ACCEPT;
};

state
: accept_state
| reject_state
;

init_state
: "in" CNT "->" CNT state_name CNT ";" { $$ = $5; }
;

simple_rule
: state_name BRK chrs CNT ";" {
	for (auto& i: $3)
		$$.insert({i, {location(), $1}});
}
;

rule_sequence
: rule_sequence CNT simple_rule { $1.merge($3); $$ = $1; }
| simple_rule
;

complex_rule
: startblock CNT rule_sequence CNT endblock {$$ = $3;}
;

rules
: simple_rule
| complex_rule
;

statedef
: state CNT "->" CNT rules { $$ = {$1, $5}; }
;

statemap
: statemap CNT statedef { $1.insert($3); $$ = $1; }
| statedef { $$.insert($1); }
;

dfa_set
: "set" CNT startblock CNT chrs CNT endblock { $$ = $5; }
;

dfabody
: startblock CNT dfa_set CNT init_state CNT statemap CNT endblock {
	$$.set   = $3;
	$$.init  = $5;

	for(auto& i: $7) {
		AST::DFA::Transition transition;
		for(auto& j: i.second) {
			if($$.set.find(j.first) == $$.set.end())
				throw syntax_error(j.second.first,
					std::format("Character '{}' not in set.\n",
						AST::print::charbyte(j.first)
					)
				);
			transition[j.first] = j.second.second;
		}
		$$.rules[i.first] = transition;
	}
}
;

dfaname
: CNT "dfa" BRK name  { $$ = $4; }
;

dfaexpr
: "(" CNT dfaunion CNT ")" {
	$$ = $3;
}
| name { $$ = AST::DFA::make_op($1); }
;

dfaintersect
: dfaintersect CNT "*" CNT dfaexpr {
	$$ = AST::DFA::make_op('*', $1, $5);
}
| dfaexpr { $$ = $1; }
;

dfaunion
: dfaintersect CNT "+" CNT dfaunion {
	$$ = AST::DFA::make_op('+', $1, $5);
}
| dfaintersect { $$ = $1; }
;

dfadef
: "=" CNT dfaunion CNT ";"  { $$ = $3; }
| dfabody { $$ = $1; }
;

dfa
: dfaname CNT dfadef {
	if(ast.find($1) != ast.end())
		throw syntax_error(location(), std::format("Redefined DFA '{}'.\n", $1));
	ast.insert_or_assign($1, $3);
}
;

source
: source optterm dfa
| dfa
;
%%

namespace yy
{
  // Report an error to the user.
  auto parser::error (const location_type& loc, const std::string& msg) -> void
  {
    std::cerr << "\nERROR: " << msg << " on " << loc << std::endl;
  }
}

/*
*/
int main() {

	Lexer<yy::parser::symbol_type> lexer;
	yy::parser parse(lexer);

    int ret = parse();
	AST::print::ast(ast);

    return ret;
}
