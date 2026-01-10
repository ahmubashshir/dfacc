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

using chr = std::set<char>;
using map = std::map<char, std::string>;
using str = std::string;
using decl = std::pair<std::string, AST::type>;
}

%{
#define PARSER_SOURCE
#include "lexer.h"
#include "ast.h"
#include <format>
#define yylex lexer.yynlex

static struct AST ast;
__attribute__((always_inline)) static inline char xdigit(char c)  {
	if(std::isdigit(c)) return c - '0';
	else if(std::isxdigit(c)) return std::tolower(c) - 'a' + 10;
	else return 0;
}

static std::string charbyte(char c) {
	if (std::isprint(c))  return std::format("{}", c);
	return std::format("@{:02x}", (int) c);
}

%}

%start dfa;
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
%type<str> name state_name ident_name BYTE
%type<chr> chrs
%type<map> simple_rule complex_rule rule_sequence rules
%type<char> CHR chr

%%

// Grammar Rules
CNT: %empty | BRK;
startblock: "{";
endblock: "}" | "}" ";";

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

chrs: chr {
	$$.insert($1);
}
| chrs BRK chr  {
	$1.insert($3);
	$$ = $1;
}
;

name: ident_name | state_name;
reject_state: state_name {
	$$ = {$1, AST::REJECT};
};

accept_state: "(" reject_state ")" {
	$$ = $2;
	$$.second = AST::ACCEPT;
};

state:
  accept_state
| reject_state
;

init_state: "in" CNT "->" CNT state_name CNT ";" {
	ast.init = $5;
};

simple_rule: state_name BRK chrs CNT ";" {
	for (auto& i: $3)
		if(ast.set.find(i) != ast.set.end()) $$.insert({i, $1});
		else throw syntax_error(location(), std::format("Character '{}' not in set", charbyte(i)));
};

rule_sequence:
  simple_rule
| rule_sequence BRK simple_rule { $1.merge($3); $$ = $1; };

complex_rule: startblock CNT rule_sequence CNT endblock {$$ = $3;};
rules: simple_rule | complex_rule;

statedef: state CNT "->" CNT rules { ast.rules[$1] = $5; };
statemap:
  statedef
| statemap CNT statedef;

dfa_set: "set" CNT startblock CNT chrs CNT endblock { ast.set = $5; };


dfabody: CNT startblock CNT dfa_set BRK init_state CNT statemap CNT endblock CNT;
dfadef: CNT "dfa" BRK name  { ast.name = $4; };
dfa: dfadef dfabody;
%%

namespace yy
{
  // Report an error to the user.
  auto parser::error (const location_type& loc, const std::string& msg) -> void
  {
    std::cerr << "\nERROR: " << msg << " on " << loc << std::endl;
  }
}

void print_ast(struct AST ast) {
	std::cout << "name: " << ast.name << std::endl;
	std::cout << "start: " << ast.init << std::endl;
	std::cout << "set: {";
	for(auto& i: ast.set)
		std::cout << " " << charbyte(i);
	std::cout << " }" << std::endl;

	std::cout << "states: {" << std::endl;
	for(auto& i: ast.rules) {
		std::cout << "\t" << i.first.first
		          << ((i.first.second == AST::ACCEPT)?"<accept>":"<reject>")
		          << ": {" << std::endl;
		for(auto& j: i.second)
			std::cout << "\t\t" << charbyte(j.first)
			          << ": " << j.second << std::endl;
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
