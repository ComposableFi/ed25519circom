clean:
	find . -name "*.r1cs" -type f -delete
	find . -name "*.sym" -type f -delete
	-find . -name "*_js" -type d | xargs rm -r
	-find . -name "*_cpp" -type d | xargs rm -r

test-forge:
	python3 generator.py
	cd forgeTest
	forge test