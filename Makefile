BINARY ?= obj/dfac
CXXFLAGS += -Isrc -I. -std=c++20 -g
LDFLAGS  += $(shell pkg-config --libs protobuf)
BISONFLAGS += --color=auto

# Echo function
<< := @echo
ifneq ($(shell eval 'echo -e'),-e)
	<< += -e
endif


<<objects>> := obj/system.lex.o obj/system.tab.o obj/ast.o


all: $(BINARY) doc

%.lex.cc: %.flex %.tab.hh
	$(<<) "  LEX\t" $(<:src/%=%)
	@flex -+ -o $(@) $(<)

%.tab.cc: %.yy %.tab.hh
	$(<<) "BISON\t" $(<:src/%=%) $(@:src/%=%)
	@bison $(BISONFLAGS) -Wnone -o $(@) $(<)

%.tab.hh: %.yy
	$(<<) "BISON\t" $(<:src/%=%) $(@:src/%=%)
	@bison $(BISONFLAGS) -Wcex -Wall --header=$(@) $(<)

obj/%.o: src/%.cc src/system.tab.hh
	$(<<) "  CXX\t" $(<:src/%=%)
	@mkdir -p $(shell dirname $(@))
	@$(CXX) -c $(<) -o $(@) $(CXXFLAGS)

doc/%.gv: src/%.yy
	$(<<) "BISON\t" $(<:src/%=%) $(@:doc/%=%)
	@mkdir -p $(shell dirname $(@))
	@bison $(BISONFLAGS) -Wnone --graph=$(@) $(<)

doc/%.html: src/%.yy
	$(<<) "BISON\t" $(<:src/%=%) $(@:doc/%=%)
	@mkdir -p $(shell dirname $(@))
	@bison $(BISONFLAGS) -Wnone --html=$(@) $(<)

doc/%.report: src/%.yy
	$(<<) "BISON\t" $(<:src/%=%) $(@:doc/%=%)
	@mkdir -p $(shell dirname $(@))
	@bison $(BISONFLAGS) -Wnone -r all --report-file=$(@) $(<)


doc/%.xml: src/%.yy
	$(<<) "BISON\t" $(<:src/%=%) $(@:doc/%=%)
	@mkdir -p $(shell dirname $(@))
	@bison $(BISONFLAGS) -Wnone --xml=$(@) $(<)


$(BINARY): $(<<objects>>)
	$(<<) "LINK\t" $(^:obj/%=%)
	@$(CXX) $(^) -o $(@) $(LDFLAGS)

clean:
	$(<<) "  RM\t" $(wildcard obj/** doc/**)
	@$(RM) -f $(wildcard obj/** doc/**)

doc: doc/system.gv doc/system.html doc/system.xml doc/system.report

.PHONY: all clean install uninstall test doc
.INTERMEDIATE: src/system.lex.cc src/system.tab.cc src/system.tab.hh
