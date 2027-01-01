NARA ?= ../nara/nara

test:
	mkdir -p build/tests
	@set -e; for file in tests/*.nara; do \
		name=$$(basename "$$file" .nara); \
		echo "Testing $$name"; \
		$(NARA) -o "build/tests/$$name" "$$file"; \
		(cd build/tests && "./$$name"); \
	done
