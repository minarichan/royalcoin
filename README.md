# Royalcoin (XVII)

![CI](https://github.com/minarichan/royalcoin/actions/workflows/test.yml/badge.svg)

A fixed-supply ERC-20 token built with Foundry and OpenZeppelin.

## Overview 
- **Name / symbol:** Royalcoin / XVII
- **Supply:** 1,000,000,000 XVII, minted once to the deployer
- **Decimals:** 18

## Design decisions
- **Fixed supply:** there is no mint function, so the supply can never grow.
- **No admin keys:** there is no owner, pause or blacklist, no one can freeze or seize tokens.
- **OpenZeppelin ERC-20:** built on audited, widely used code instead of custom token logic.

## Getting started 
```bash

git clone --recursive https://github.com/minarichan/royalcoin.git

cd royalcoin

forge build

forge test -vv

```

## Tests
Tests cover metadata, initial supply, transfers and failed transfers on insufficient balance.

## Coverage
`src/Royalcoin.sol`: 100% lines, statements and functions (`forge coverage`).

## Deployment 
Sepolia: [0x1b61E824295E5593863DD6995a430fb5b1BDBD9e](https://sepolia.etherscan.io/address/0x1b61E824295E5593863DD6995a430fb5b1BDBD9e)

## Merkle Airdrop
A gas-efficient airdrop: only a 32-byte Merkle root is stored on-chain, and each recipient proves their allocation with a proof generated off-chain.

Sepolia: [0xF48D2739C3C8bca325A893C8FF84Bb709856501C](https://sepolia.etherscan.io/address/0xF48D2739C3C8bca325A893C8FF84Bb709856501C)

### How it works 
1. `merkle/generate.js` builds a tree from `(address, amount)` pairs using OpenZeppelin's `StandardMerkleTree` and writes `tree.json`.
2. The contract is deployed with the tree's root and funded with the total allocation.
3. A recipient calls `claim(account, amount, proof)`. The contract rebuilds the leaf (`keccak256(bytes.concat(keccak256(abi.encode(account, amount))))`, double-hashed to prevent second-preimage attacks) and checks it against the root with `MerkleProof.verify`.
4. Each address can claim once. Repeat claims revert with `AlreadyClaimed`, and wrong proofs revert with `InvalidProof`.

### Generate and deploy
```bash
cd merkle && npm install && node generate.js   # prints root and proofs
cd ..
export MERKLE_ROOT=<root>
forge script script/DeployAirdrop.s.sol --rpc-url $SEPOLIA_RPC_URL --account deployer --broadcast --verify
```
### Claim
```bash
cast send <airdrop> "claim(address,uint256,bytes32[])" <account> <amount> "[<proof>]" --rpc-url $SEPOLIA_RPC_URL --account deployer
```
## License
MIT