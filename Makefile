.PHONY: install plan install-tag install-confirm check-assistant-config

install:
	./install.sh

plan:
	DRY_RUN=1 ./install.sh

install-tag:
	TAG=$(TAG) ./install.sh

install-confirm:
	CONFIRM_MODE=1 ./install.sh

check-assistant-config:
	bash lib/check-assistant-config.sh
