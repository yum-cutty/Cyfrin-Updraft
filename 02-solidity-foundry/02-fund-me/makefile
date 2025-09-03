include .env

.PHONY: solidity

ARGS := $(wordlist 2, 99, $(MAKECMDGOALS))

solidity:
	@bash <(curl -s https://raw.githubusercontent.com/yum-cutty/header/main/src/double_slash.sh) $(ARGS)

%:
	@:

all: clean build scripts tests

build:; forge build

clean:; forge clean

# use this to fork test on sepolia
tests:; forge test --fork-url $(SEPOLIA_FORK_URL)

scripts:; forge script script/FundMe.s.sol --broadcast