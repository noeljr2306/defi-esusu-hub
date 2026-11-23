import { createPublicClient, http, type Hex } from "viem";
import { generatePrivateKey, privateKeyToAccount } from "viem/accounts";
import { entryPoint07Address } from "viem/account-abstraction";
import { createSmartAccountClient } from "permissionless";
import { toSimpleSmartAccount } from "permissionless/accounts";
import { createPimlicoClient } from "permissionless/clients/pimlico";
import { CHAIN, RPC_URL } from "./config";

export const publicClient = createPublicClient({ chain: CHAIN, transport: http(RPC_URL) });

const entryPoint = { address: entryPoint07Address, version: "0.7" } as const;

/**
 * DEMO ONLY. The signing key lives in this browser.
 * Production: replace this with a social-login / passkey wallet provider's signer.
 * `toSimpleSmartAccount({ owner })` accepts any viem account or EIP-1193 provider.
 */
function getDemoOwner() {
  const KEY = "esusu.demo.owner";
  let pk = localStorage.getItem(KEY) as Hex | null;
  if (!pk) {
    pk = generatePrivateKey();
    localStorage.setItem(KEY, pk);
  }
  return privateKeyToAccount(pk);
}

async function build() {
  const bundlerUrl = `${window.location.origin}/api/bundler`; // our server proxy, not Pimlico directly
  const pimlico = createPimlicoClient({ transport: http(bundlerUrl), entryPoint });
  const account = await toSimpleSmartAccount({
    client: publicClient,
    owner: getDemoOwner(),
    entryPoint,
  });

  const policy = process.env.NEXT_PUBLIC_SPONSORSHIP_POLICY_ID;
  return createSmartAccountClient({
    account,
    chain: CHAIN,
    bundlerTransport: http(bundlerUrl),
    paymaster: pimlico,
    ...(policy ? { paymasterContext: { sponsorshipPolicyId: policy } } : {}),
    userOperation: {
      estimateFeesPerGas: async () => (await pimlico.getUserOperationGasPrice()).fast,
    },
  });
}

let cached: ReturnType<typeof build> | undefined;
export const smartClient = () => (cached ??= build());