.PHONY: build clean run chromium

build:
	docker compose build

clean:
	docker rm -f $$(docker ps -aq) || true
	docker system prune -a --volumes -f

run:
	docker compose -f compose.yaml up

chromium:
	chromium \
	--remote-debugging-port=9222 \
	--remote-debugging-address=0.0.0.0 \
	--remote-allow-origins=\"*\" \
	--user-data-dir=/tmp/chrome-debug \
	--silent-debugger-extension-api
