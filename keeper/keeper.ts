import {
  createPublicClient,
  createWalletClient,
  http,
  parseAbi,
  type Address,
  type Hex,
} from "viem";
import { privateKeyToAccount } from "viem/accounts";
import { sepolia } from "viem/chains";

const hub = process.env.HUB_ADDRESS as Address;
const rpc = process.env.SEPOLIA_RPC_URL;
const abi = parseAbi([
  "function poolCount() view returns (uint256)",
  "function canSettle(uint256) view returns (bool)",
  "function settleCycle(uint256)",
]);

const account = privateKeyToAccount(process.env.PRIVATE_KEY as Hex);
const pub = createPublicClient({ chain: sepolia, transport: http(rpc) });
const wallet = createWalletClient({
  account,
  chain: sepolia,
  transport: http(rpc),
});

async function tick() {
  const count = Number(
    await pub.readContract({ address: hub, abi, functionName: "poolCount" }),
  );
  for (let id = 1n; id <= BigInt(count); id++) {
    if (
      await pub.readContract({
        address: hub,
        abi,
        functionName: "canSettle",
        args: [id],
      })
    ) {
      const tx = await wallet.writeContract({
        address: hub,
        abi,
        functionName: "settleCycle",
        args: [id],
      });
      await pub.waitForTransactionReceipt({ hash: tx });
      console.log(
        new Date().toISOString(),
        "settled circle",
        id.toString(),
        tx,
      );
    }
  }
}

console.log("Keeper running…");
tick().catch(console.error);
setInterval(() => tick().catch(console.error), 30_000);
