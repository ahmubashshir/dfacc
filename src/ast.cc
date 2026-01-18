#include <iostream>
#include "ast.h"

namespace AST {
	namespace print {
		std::string charbyte(char c) {
			if (std::isprint(c))  return std::format("{}", c);
			return std::format("@{:02x}", (int) c);
		}
		void op(DFA::op o) {
			if(std::holds_alternative<std::string>(*o)) {
				std::cout << std::get<std::string>(*o);
			} else {
				std::cout << "(";
				auto b = std::get<DFA::binop>(*o);
				op(b.left);
				std::cout << " " << b.op << " ";
				op(b.right);
				std::cout << ")";
			}
		}
		void def(DFA::def d) {
				std::cout << "start: " << d.init << std::endl;
				std::cout << "set: {";
				for(auto& i: d.set)
					std::cout << " " << charbyte(i);
				std::cout << " }" << std::endl;

				std::cout << "states: {" << std::endl;
				for(auto& i: d.rules) {
					std::cout << "\t" << i.first.first
							  << ((i.first.second == ::AST::ACCEPT)?"<accept>":"<reject>")
							  << ": {" << std::endl;
					for(auto& j: i.second)
						std::cout << "\t\t" << charbyte(j.first)
								  << ": " << j.second << std::endl;
					std::cout << "\t}" << std::endl;
				}
				std::cout << "}" << std::endl;
		}

		void ast(::AST::AST& ast) {
			for (auto& [name, dfa]: ast) {
				std::cout << "name: " << name << std::endl;
				if(std::holds_alternative<DFA::op>(dfa)) {
					std::cout << "operation: ";
					op(std::get<DFA::op>(dfa));
					std::cout << std::endl;
				} else {
					def(std::get<DFA::def>(dfa));
				}
				std::cout << " ======= " << std::endl;
			}
		}
	}

	using variantop = std::variant<DFA::binop, std::string>;
	namespace DFA {
		op make_op(std::string s) {
			return std::make_shared<variantop>(s);
		}

		op make_op(char c, op left, op right) {
			return std::make_shared<variantop>(binop {c, left, right});
		}
	}

}
