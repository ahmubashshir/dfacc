#ifndef __AST_H__
#define __AST_H__

#include <set>
#include <map>
#include <string>
#include <algorithm>
#include <variant>
#include <memory>
#include <format>

namespace AST {
	enum RuleType { ACCEPT, REJECT };

	namespace DFA {
		using Set = std::set<char>;
		using Transition = std::map<char, std::string>;
		using State = std::pair<std::string, enum RuleType>;
		using Rules = std::map<DFA::State, DFA::Transition>;
		class binop;
		using op  = std::shared_ptr<std::variant<binop, std::string>>;


		class def {
			public:
				DFA::Set set;
				std::string init;
				DFA::Rules rules;
		};


		class binop {
			public:
				char op;
				DFA::op left;
				DFA::op right;
		};

		using dfa = std::variant<op, def>;
		op make_op(std::string s);
		op make_op(char c, op left, op right);
	}

	namespace print {
		std::string charbyte(char c);
		void op(std::shared_ptr<DFA::op> o);
		void def(DFA::def d);
		void ast(std::map<std::string, DFA::dfa>& ast);
	}

	using ast = std::map<std::string, AST::DFA::dfa>;
}
#endif /* __AST_H__ */
