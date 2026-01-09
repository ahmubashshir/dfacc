#ifndef __AST_H__
#define __AST_H__

#include <set>
#include <map>
#include <string>
#include <algorithm>

struct AST {
	enum type { ACCEPT, REJECT };
	std::string name;
	std::set<char> set;
	std::string init;
	std::map<std::pair<std::string, enum type>, std::map<char, std::string>> rules;
};

#endif /* __AST_H__ */
