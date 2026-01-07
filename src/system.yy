/* parser.yy (Bison file) */
/* vim: ft=yacc: */

%language "c++"
%require "3.2"
%define api.token.constructor
%define api.value.type variant

%define parse.error detailed
%define parse.trace true
%define parse.lac full

%code requires // *.hh
{
#include "lexer.h"
#include "location.h"
#include "util.h"
#include <set>

using chr = std::set<char>;
using map = std::map<std::string, std::set<char>>;
using str = std::string;
}

%{
#define PARSER_SOURCE
#include "lexer.h"
#include "ast.h"
#define yylex lexer.yynlex

static struct AST ast;
static std::string    state;

%}

//%locations
//%define api.location.type {yy::location}
%start dfa;
%parse-param {Lexer<symbol_type> &lexer}
%token CHR  BRK ident_name state_name
%token
  DFA     "dfa"
  SET     "set"
  INIT    "in"
  NEXT     "->"
  RPREN   "("
  LPREN   ")"
  RCURL   "{"
  LCURL   "}"
  TERM    ";"
;

%type<str> reject_state accept_state state name state_name ident_name
%type<chr> chrs
%type<map> simple_rule complex_rule
%type<char> CHR

%%

// Grammar Rules
CNT: %empty | BRK;
startblock: "{";
endblock: "}" | "}" ";";

chrs: CHR {
	$$.insert($1);
}
| chrs BRK CHR  {
	$$.insert($3);
}
;

name: ident_name | state_name;
reject_state: state_name {
	$$ = $1;
	if (ast.states.find($1) == ast.states.end()) {
		ast.states.insert({$1, AST::REJECT});
		ast.rules.insert({$1, {}});
	}
};

accept_state: "(" reject_state ")" {
	$$ = $2;
	ast.states[$2] = AST::ACCEPT;
};

state:
  accept_state { $$ = $1; }
| reject_state { $$ = $1; }
;

init_state: "in" CNT "->" CNT reject_state CNT ";" {
	ast.init = $5;
};

simple_rule: state BRK chrs CNT ";" {
	ast.rules[state].insert({$1, $3});
};

rule_sequence: simple_rule |  rule_sequence BRK simple_rule;
complex_rule: startblock CNT rule_sequence CNT endblock;
rules: simple_rule | complex_rule;

statedef: state CNT "->" CNT rules { state = $1; };
statemap: statedef | statedef statemap;

dfa_set: "set" CNT startblock CNT chrs CNT endblock { ast.set = $5; };


dfabody: CNT startblock CNT dfa_set BRK init_state CNT statemap CNT endblock CNT;
dfadef: CNT "dfa" BRK name  { ast.name = $4; };
dfa: dfadef dfabody;
%%

namespace yy
{
  // Report an error to the user.
  auto parser::error (const std::string& msg) -> void
  {
    std::cerr << "\nERROR: " << msg << " on line " << lexer.lineno() << std::endl;
  }
}

void print_ast(struct AST ast) {
	std::cout << "name: " << ast.name << std::endl;
	std::cout << "start: " << ast.init << std::endl;
	std::cout << "set: {";
	for(auto& i: ast.set)
		std::cout << " " << i;
	std::cout << " }" << std::endl;

	std::cout << "states: {" << std::endl;
	for(auto& i: ast.states)
		std::cout << "\t" << i.first << ":\t" << i.second << std::endl;
	std::cout << "}" << std::endl;

	std::cout << "rules: {" << std::endl;
	for(auto& i: ast.rules) {
		std::cout << "\t" << i.first << ": {" << std::endl;
		for(auto& j: i.second) {
			std::cout << "\t\t" << j.first << ":";
			for(auto& k: j.second)
				std::cout << " " << k;
			std::cout << std::endl;
		}
		std::cout << "\t}" << std::endl;
	}
	std::cout << "}" << std::endl;
}

int main() {

	Lexer<yy::parser::symbol_type> lexer;
	yy::parser parse(lexer);

    int ret = parse();
	print_ast(ast);

    return ret;
}
