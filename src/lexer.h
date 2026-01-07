#ifndef LEXER_H
#define LEXER_H
#if !defined(yyFlexLexerOnce)
#include <FlexLexer.h>
#endif

template <class T>
class Lexer : public yyFlexLexer {
	public:
		T yynlex();
};

#endif
