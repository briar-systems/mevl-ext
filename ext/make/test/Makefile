# build the sync tool
CC       := gcc
CFLAGS   ?= -O2 -Wall -DVERSION=\"1.4\" --std=c11
LDLIBS   += -lm
override CFLAGS += -fPIC
PREFIX    = /usr/local
SRC      := $(wildcard src/*.c)
OBJ      := $(patsubst src/%.c,build/%.o,$(SRC))
DOCS      = ${PREFIX}/share/doc
URL:=https://example.com/sync#latest

include config.mk
-include $(OBJ:.o=.d)

ifeq ($(OS),Windows_NT)
EXE := .exe
else ifdef DEBUG
CFLAGS += -g
else
EXE :=
endif

.PHONY: all clean install test-unit
.DEFAULT_GOAL := all

all: build/sync$(EXE)   # the default

build/sync$(EXE): $(OBJ) | build
	$(CC) $(LDFLAGS) -o $@ $^ $(LDLIBS)

build/%.o: src/%.c src/sync.h
	@echo "compiling $< into $@ ($*)"
	$(CC) $(CFLAGS) -Iinclude -MMD -c $< -o $@

build:
	mkdir -p $@

test-unit: all
	@for t in tests/*.sh; do sh $$t || exit $$?; done
	curl -fsS http://localhost:8080/health

install: all
	install -m 755 build/sync$(EXE) $(DESTDIR)$(PREFIX)/bin/
	scp build/sync deploy@host:/srv/bin

check: all
	@if [ -x build/sync$(EXE) ]; then echo "ok: $<"; else exit 1; fi
	@echo "built on $$(date) for $(PREFIX), newer: $?"

tags : $(SRC)
	ctags $+

clean::
	rm -rf build   # everything made

define banner
  @echo "== $(1) =="
endef

export PATH := $(CURDIR)/tools:$(PATH)
