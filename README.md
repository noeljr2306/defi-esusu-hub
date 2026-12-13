# DeFi Esusu Hub

Rotating savings circles (esusu / isusu / adashe) on-chain. Contributions earn yield, payouts run automatically, and people use it without ever holding ETH or paying gas.

> Testnet demo (Sepolia). Not audited. Do not use with real money.

![Dashboard](preview.png)

## What it does

1. Someone starts a **circle**: how much each person pays, how often, and how many people.
2. Members join. When the last seat fills, the circle starts.
3. Each round, every member pays in. Funds are routed to a lending pool (Aave V3 interface) to earn yield while they wait.
4. When the round ends and everyone has paid, the next member in line receives the full pot plus the interest earned.
5. Wallets are ERC-4337 smart accounts and a paymaster pays the network fees, so users never need ETH.

## Architecture

```
User ─ MetaMask / demo wallet ─► Smart account (ERC-4337)
                                     │ UserOperation (gas paid by paymaster)
                                     ▼
                        Bundler ─► EntryPoint
                                     ▼
              EsusuHub ─► AaveYieldRouter ─► Aave V3 pool (yield)
                 ▲
 settleCycle()   │
 Keeper / Chainlink CRE ─► EsusuAutomation (checkUpkeep / performUpkeep)

 Dashboard (Next.js) ─► reads hub, shows USD + NGN (LocalCurrencyOracle / FX rate)
```

## Contracts (`src/`)

| Contract | Job |
|---|---|
| `EsusuHub` | Singleton that stores all circles, members, contributions and rotation |
| `AaveYieldRouter` | Supplies pooled funds to Aave and tracks each circle's share with scaled balances |
| `EsusuAutomation` | Chainlink-style `checkUpkeep` / `performUpkeep` that settles every circle that is due |
| `LocalCurrencyOracle` | Converts USD to local currency using a Chainlink price feed with staleness checks |

## Tests

`forge test` runs [N] unit and fuzz tests covering circle lifecycle, yield accounting, oracle checks, automation batching, and smart-account compatibility.

## Run it

```bash
# contracts
forge install && forge test

# demo deployment on Sepolia (mock token + mock lending pool + hub + automation)
forge script script/DeployDemo.s.sol:DeployDemo --rpc-url sepolia --broadcast --slow --gas-estimate-multiplier 800

# dashboard
cd web && bun install && bun dev

# backup keeper (settles due circles every 30s)
cd keeper && bun install && HUB_ADDRESS=<hub> bun --env-file=../.env keeper.ts
```

Copy `.env.example` files and fill in your RPC URL, Pimlico key and deployer key. Never commit `.env`.

## Deployed on Sepolia (demo set)

| | Address |
|---|---|
| EsusuHub | `0xA67D39DECE6325a27FEA03ae328CD507eb3FD4fA` |
| EsusuAutomation | `0x847640309b47e589a05C498e3312066e507f3F18` |
| Mock USDC | `0xA12383d7Ea494D90Acbc21a7C4DFCC5470F84363` |
| Mock Aave pool | `0xfF0ef5cC02F88A8aE4f24698a29D11c638fB040e` |

## Status and honest limitations

- **Mock lending pool on Sepolia.** The public Aave Sepolia USDC market hit its supply cap (error `51`), so deposits were refused. The demo uses a mock pool that implements the same three functions. [Optional: the real Aave integration is verified against a mainnet fork in `test/fork`.]
- **Chainlink CRE workflow:** built and simulated end to end; deployment is waiting on Chainlink deploy access. A small backup keeper settles circles in the meantime. Settlement is permissionless, so anyone can trigger it.
- **Naira rate:** the dashboard uses a public FX API. `LocalCurrencyOracle` is written and tested, but not deployed, because there is no NGN/USD Chainlink feed on Sepolia.
- **Wallets:** sign in with MetaMask (smart account created automatically) or a browser demo wallet. Social login (email / Google) is next.
- **Missed payments:** if one member never pays, that round stalls and there is no refund path yet. A default policy (collateral or penalties) is the top hardening item.
- Not audited. No pause switch yet. Stablecoin depeg risk is not handled.

## Roadmap

Foundry invariant tests, a Monte Carlo risk notebook, a default/penalty policy, a pause guardian, embedded-wallet social login, and the Chainlink CRE workflow going live.

## Lessons learned building it

- Sepolia now prices contract deployment far above Foundry's local simulation, so deploys needed a much higher gas multiplier.
- Chainlink CRE reads finalized blocks, about 13 minutes behind the chain tip.
- Wallets with smart-account delegation allow only one pending transaction at a time.
- Public testnet markets fill their caps. Design demos so they don't depend on them.