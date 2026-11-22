import { createPublicClient, encodeFunctionData, http, parseAbi, parseUnits, type Address, type Hex } from "viem";
import { generatePrivateKey, privateKeyToAccount } from "viem/accounts";
import { entryPoint07Address } from "viem/account-abstraction";
import { sepolia } from "viem/chains";
import { createSmartAccountClient } from "permissionless";
import { toSimpleSmartAccount } from "permissionless/accounts";
import { createPimlicoClient } from "permissionless/clients/pimlico";

const need = (k: string) => {
  const v = process.env[k];
  if (!v) throw new Error(`Missing ${k} in .env`);
  return v;
};

const hub = need("HUB_ADDRESS") as Address;
const token = need("TOKEN_ADDRESS") as Address;
const pimlicoUrl = `https://api.pimlico.io/v2/sepolia/rpc?apikey=${need("PIMLICO_API_KEY")}`;

const hubAbi = parseAbi([
  "function createPool(address token, uint96 contribution, uint32 cycleDuration, uint16 maxMembers) returns (uint256)",
]);

async function main() {
  // 1) The signer. In the real app this is the key held by a social-login / passkey wallet provider.
  //    For this demo we generate one; set OWNER_PRIVATE_KEY in .env to reuse the same wallet.
  const ownerKey = (process.env.OWNER_PRIVATE_KEY as Hex) ?? generatePrivateKey();
  const owner = privateKeyToAccount(ownerKey);

  const publicClient = createPublicClient({ chain: sepolia, transport: http(need("SEPOLIA_RPC_URL")) });

  const pimlico = createPimlicoClient({
    transport: http(pimlicoUrl),
    entryPoint: { address: entryPoint07Address, version: "0.7" },
  });

  // 2) The user's smart account. Its address exists before it is ever deployed.
  const account = await toSimpleSmartAccount({
    client: publicClient,
    owner,
    entryPoint: { address: entryPoint07Address, version: "0.7" },
  });
  console.log("Smart account (holds 0 ETH):", account.address);

  const smartAccountClient = createSmartAccountClient({
    account,
    chain: sepolia,
    bundlerTransport: http(pimlicoUrl),
    paymaster: pimlico, // the paymaster pays the gas
    ...(process.env.SPONSORSHIP_POLICY_ID
      ? { paymasterContext: { sponsorshipPolicyId: process.env.SPONSORSHIP_POLICY_ID } }
      : {}),
    userOperation: {
      estimateFeesPerGas: async () => (await pimlico.getUserOperationGasPrice()).fast,
    },
  });

  // 3) A gasless action: create a savings circle. For deposits you would batch two calls here:
  //    [token.approve(hub, amount), hub.contribute(poolId)] so the user taps once.
  const opHash = await smartAccountClient.sendUserOperation({
    calls: [
      {
        to: hub,
        data: encodeFunctionData({
          abi: hubAbi,
          functionName: "createPool",
          args: [token, parseUnits("10", 6), 3600, 2],
        }),
      },
    ],
  });
  console.log("UserOperation sent:", opHash);

  const receipt = await smartAccountClient.waitForUserOperationReceipt({ hash: opHash });
  console.log("Mined in tx:", receipt.receipt.transactionHash);
  console.log("Owner key (save as OWNER_PRIVATE_KEY to reuse this wallet):", ownerKey);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});