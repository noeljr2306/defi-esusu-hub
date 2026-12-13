import { parseAbi, type Address } from "viem";
import { sepolia } from "viem/chains";

export const CHAIN = sepolia;
export const HUB = process.env.NEXT_PUBLIC_HUB_ADDRESS as Address;
export const USDC = process.env.NEXT_PUBLIC_TOKEN_ADDRESS as Address;
export const RPC_URL =
  process.env.NEXT_PUBLIC_SEPOLIA_RPC_URL ??
  "https://ethereum-sepolia-rpc.publicnode.com";

export const hubAbi = parseAbi([
  "function poolCount() view returns (uint256)",
  "function getPool(uint256 poolId) view returns ((address token, uint96 contribution, address creator, uint32 cycleDuration, uint16 maxMembers, uint16 memberCount, uint16 currentCycle, uint8 status, uint40 startTime))",
  "function isMember(uint256 poolId, address account) view returns (bool)",
  "function hasContributed(uint256 poolId, address account) view returns (bool)",
  "function poolBalance(uint256 poolId) view returns (uint256)",
  "function currentRecipient(uint256 poolId) view returns (address)",
  "function cycleEndTime(uint256 poolId) view returns (uint256)",
  "function createPool(address token, uint96 contribution, uint32 cycleDuration, uint16 maxMembers) returns (uint256)",
  "function joinPool(uint256 poolId)",
  "function contribute(uint256 poolId)",
]);

export const erc20Abi = parseAbi([
  "function balanceOf(address account) view returns (uint256)",
  "function approve(address spender, uint256 amount) returns (bool)",
  "function mint(address to, uint256 amount)",
]);
