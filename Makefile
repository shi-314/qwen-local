# The launcher owns the defaults. Make forwards command-line overrides.
export CTX PORT UBATCH DRAFT PROMPT SEED
.PHONY: start stop restart status logs run download verify image

start stop restart status:
	@./scripts/server.sh $@

logs:
	@tail -n 40 -f server.log

run:
	@./start-qwen4.sh

download:
	@./scripts/download.sh

verify:
	@cd models && shasum -a 256 -c ../models.sha256

image:
	@./generate-image.sh
