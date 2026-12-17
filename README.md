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

## Uniswap v3 Liquidity (Sepolia)
XVII is tradeable on Sepolia through a Uniswap v3 pool paired with WETH.

- Pool (XVII/WETH, 1% fee): [0xa5F14b0BD2f3F2EAc1D53B15A06B264Ce3d248D7](https://sepolia.etherscan.io/address/0xa5F14b0BD2f3F2EAc1D53B15A06B264Ce3d248D7)
- Initial liquidity: 1,000,000 XVII + 0.02 WETH, full range (position NFT #235100)
- Starting price: 1 XVII = 0.00000002 WETH

### How it was set up
Everything was done with `cast` against the official Uniswap v3 Sepolia contracts, without a UI:
1. Wrap ETH into WETH (`deposit()`), since pools only hold ERC-20 tokens.
2. Approve exact amounts (not unlimited) for the NonfungiblePositionManager.
3. `createAndInitializePoolIfNecessary`: tokens are sorted by address (XVII = `token0`), and the price is set as `sqrtPriceX96 = sqrt(token1/token0) * 2^96`.
4. `mint` a full-range position (ticks ±887200, multiples of the tick spacing of 200).
5. Test swap via SwapRouter02 `exactInputSingle`: 0.002 WETH returned ~90,082 XVII, matching the constant-product formula `x * y = k` after the 1% fee.

### Lesson learned
The first pool (0.3% tier) was initialized with a typo in `sqrtPriceX96`, which made the price 100x too high. Since a pool's initial price can only be set once, a new pool was created on the 1% tier. On mainnet, a mispriced pool would be arbitraged by bots right away.

## Token Vesting

`TokenVesting` releases tokens to a beneficiary on a cliff + linear schedule. Nothing is claimable before the cliff; after it, tokens unlock linearly until the end of the duration.

- Contract (verified): [0x036248EDCA2525E06B628857221516aB57c903B2](https://sepolia.etherscan.io/address/0x036248EDCA2525E06B628857221516aB57c903B2#code)
- Demo schedule: 10,000 XVII, 10-minute cliff, 1-hour duration
- `release()` before the cliff reverts with `NothingToRelease`
- [Release of 5,000 XVII at 50%](https://sepolia.etherscan.io/tx/0x2b408960986af93e836d50326639f7054fb737d40de29c7058b5299aff667ec1)
- 9 Foundry tests, 100% coverage

## License
MIT
