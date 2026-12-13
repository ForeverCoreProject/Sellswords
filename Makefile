# Sellswords - a World of Warcraft addon; nothing to compile.
#   make data      regenerate Data.lua (tools/gendata.py)
#   make test      headless tests (Lua 5.1+ with a stubbed WoW API)
#   make install   link this checkout into the game's AddOns folder (set WOW_ADDONS)
#   make package   dist/Sellswords-<version>.zip, ready to unzip into AddOns

VERSION := $(shell awk '/^.. Version:/ { print $$3 }' Sellswords.toc)
LUA ?= lua

.PHONY: test check install package clean data

test:
	$(LUA) tests/run.lua .

check: test

install:
	@test -n "$(WOW_ADDONS)" || { echo "Set WOW_ADDONS to the game's Interface/AddOns folder"; exit 1; }
	ln -sfn "$(CURDIR)" "$(WOW_ADDONS)/Sellswords"

package:
	rm -rf dist && mkdir -p dist/Sellswords
	cp -R Sellswords.toc LICENSE README.md Data.lua Core.lua Map.lua dist/Sellswords/
	cd dist && zip -qr Sellswords-$(VERSION).zip Sellswords
	@echo dist/Sellswords-$(VERSION).zip

clean:
	rm -rf dist

# Data.lua from tools/brokers.tsv and the client's UiMap DB2 files (DBC=... for another folder).
data:
	python3 tools/gendata.py $(if $(DBC),--dbc $(DBC))
