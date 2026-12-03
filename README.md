# BobToken — ERC-20 from scratch

[![Tests](https://github.com/ethbob/erc20-from-scratch/actions/workflows/test.yml/badge.svg)](https://github.com/ethbob/erc20-from-scratch/actions/workflows/test.yml)
![Solidity](https://img.shields.io/badge/Solidity-0.8.24-363636?logo=solidity)
![Foundry](https://img.shields.io/badge/Built%20with-Foundry-FFDB1C)

An ERC-20 token written **from scratch** — no OpenZeppelin import — to show a full understanding of the
[EIP-20](https://eips.ethereum.org/EIPS/eip-20) standard, plus a capped, owner-mintable, burnable token on top of it.
Tested with Foundry: unit tests, fuzz tests and stateful invariant tests.

## Features

| | |
|---|---|
| **Full EIP-20** | `transfer`, `approve`, `transferFrom`, `allowance`, `balanceOf`, `totalSupply`, `Transfer` / `Approval` events |
| **Metadata** | `name`, `symbol`, `decimals` (18) |
| **Hard cap** | `MAX_SUPPLY = 1,000,000 BOB`, enforced on every mint |
| **Owner-only mint** | Minimal hand-written ownership with `transferOwnership` |
| **Burn** | `burn` (own tokens) and `burnFrom` (via allowance) |
| **Infinite approval** | Allowance of `type(uint256).max` is never decreased — saves gas for trusted spenders |
| **EIP-6093 errors** | Standard custom errors (`ERC20InsufficientBalance`, …) instead of revert strings — cheaper and decodable |

## Design notes

- **One state-changing function.** Transfer, mint and burn all go through `_update(from, to, value)`.
  The invariant *sum of balances == totalSupply* is therefore maintained in a single place.
- **Checked where it matters, `unchecked` where it is proven safe.** Supply grows with a checked addition
  (overflow reverts); balance subtraction is `unchecked` only after an explicit `balance >= value` check.
- **Deployer ≠ owner.** The constructor mints through an internal function, so the token can be deployed by
  one address (e.g. a deploy script) and owned by another (e.g. a multisig).
- **Known ERC-20 limitation — approve race.** Changing a non-zero allowance to another non-zero value can be
  front-run by the spender. Documented in code; the safe user flow is `approve(0)` → `approve(new)`.

## Project structure

```
src/
  IERC20.sol         EIP-20 interface + metadata extension
  ERC20.sol          Abstract from-scratch implementation
  BobToken.sol       Capped, mintable, burnable token
test/
  BobToken.t.sol            31 unit tests + 3 fuzz tests
  BobToken.invariant.t.sol  Handler-based invariant tests
script/
  Deploy.s.sol       Deployment script (local Anvil / Sepolia)
```

## Tests

```
36 passing
  31 unit tests     — every function, every revert path, every event
   3 fuzz tests     — 1,000 random runs each (transfer, transferFrom, mint vs cap)
   2 invariants     — 256 runs × 50 random calls:
                      • sum of all balances == totalSupply
                      • totalSupply <= MAX_SUPPLY
```

## Getting started

**Requirements:** [Foundry](https://book.getfoundry.sh/getting-started/installation)

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

**Clone, install, build, test:**

```bash
git clone --recursive https://github.com/ethbob/erc20-from-scratch.git
cd erc20-from-scratch
forge build
forge test -vv
```

**Coverage and gas report:**

```bash
forge coverage
forge test --gas-report
```

## Deploy

**Local (Anvil):**

```bash
anvil                                   # terminal 1: local chain with 10 funded accounts
forge script script/Deploy.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --private-key <first Anvil private key> \
  --broadcast                           # terminal 2
```

**Sepolia testnet** (keys stay in an encrypted keystore, never in files):

```bash
cast wallet import deployer --interactive
forge script script/Deploy.s.sol --rpc-url $SEPOLIA_RPC_URL --account deployer --broadcast
```

## Interact with `cast`

```bash
cast call <TOKEN> "balanceOf(address)(uint256)" <ADDRESS> --rpc-url http://127.0.0.1:8545
cast send <TOKEN> "transfer(address,uint256)" <TO> 1000000000000000000 --private-key <KEY> --rpc-url http://127.0.0.1:8545
```

## Roadmap

Part of my smart-contract portfolio — next: ERC-721 from scratch → staking contract → mini-AMM.

## License

MIT
