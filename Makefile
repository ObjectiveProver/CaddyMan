# CaddyMan follows the service-project convention: `build` makes one
# static binary, `install` copies that already built binary to ~/.local/bin
# and the config template to ~/.config/caddyman/ (it never builds),
# `uninstall` removes the binary, `clean` the build.
# CaddyMan needs no secrets, so there is no .env file to install.

BIN        := caddyman
PREFIX     ?= $(HOME)/.local
BINDIR     := $(PREFIX)/bin
CONFIG_DIR := $(HOME)/.config/$(BIN)
CONFIG     := $(CONFIG_DIR)/config.json
TEMPLATE   := config.template.json

# Static (no cgo), so the binary runs on any Linux server without Go or a
# matching libc there.
build:
	CGO_ENABLED=0 go build -trimpath -o $(BIN) .

# An existing config is never changed without asking: Update (default; add
# the template's missing fields, nothing is removed or changed), Keep,
# or Replace (after a timestamped backup). Without a terminal it is kept.
# It never builds: run `make build` on the build machine first, so the machine
# that installs needs only make and the binary, not Go.
install:
	@if [ ! -f $(BIN) ]; then \
		echo "no ./$(BIN) to install: run make build on the build machine first" >&2; \
		exit 1; \
	fi
	install -Dm755 $(BIN) $(BINDIR)/$(BIN)
	@echo "installed $(BINDIR)/$(BIN)"
	@set -e; \
	if [ ! -e "$(CONFIG)" ]; then \
		install -Dm644 $(TEMPLATE) "$(CONFIG)"; \
		echo "installed $(CONFIG) from $(TEMPLATE)"; \
	elif [ ! -t 0 ]; then \
		echo "kept the existing $(CONFIG) (no terminal to ask; run make install from a terminal to update or replace it)"; \
	else \
		printf '%s already exists. [U]pdate it with new fields, [k]eep it, or [r]eplace it (a backup is kept)? ' "$(CONFIG)"; \
		read answer; \
		case "$$answer" in \
		k|K) echo "kept $(CONFIG)" ;; \
		r|R) backup="$(CONFIG).$$(date +%Y%m%d-%H%M%S).bak"; \
		     cp -p "$(CONFIG)" "$$backup"; \
		     install -m644 $(TEMPLATE) "$(CONFIG)"; \
		     echo "replaced $(CONFIG) (backup: $$backup)" ;; \
		*)   $(BINDIR)/$(BIN) config update "$(CONFIG)" ;; \
		esac; \
	fi
	@echo "first time? see the README's Quick start, then run 'caddyman check'"

# Caddy, the site files CaddyMan wrote and the config are left alone.
uninstall:
	rm -f $(BINDIR)/$(BIN)
	@echo "removed $(BINDIR)/$(BIN); config kept in $(CONFIG_DIR); Caddy and the site files left as they are"

clean:
	rm -f $(BIN)

vet:
	go vet ./...

test:
	go test ./...

.PHONY: build install uninstall clean vet test
