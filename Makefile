.PHONY: build clean run chromium

build:
	docker compose --progress=plain --env-file .env.secrets --env-file .env build

clean:
	docker compose --env-file .env.secrets --env-file .env down --rmi local --remove-orphans
	docker builder prune -a -f

run:
	docker compose --env-file .env.secrets --env-file .env -f compose.yaml up

chromium:
	chromium \
	--remote-debugging-port=9222 \
	--remote-debugging-address=127.0.0.1 \
	--remote-allow-origins=\"*\" \
	--user-data-dir=/tmp/chrome-debug \
	--silent-debugger-extension-api
