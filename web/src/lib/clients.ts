import {
  createPublicClient,
  createWalletClient,
  custom,
  http,
  type Address,
  type EIP1193Provider,
  type Hex,
} from "viem";
import { generatePrivateKey, privateKeyToAccount } from "viem/accounts";
import { entryPoint07Address } from "viem/account-abstraction";
import { createSmartAccountClient } from "permissionless";
import { toSimpleSmartAccount } from "permissionless/accounts";
import { createPimlicoClient } from "permissionless/clients/pimlico";
import { CHAIN, RPC_URL } from "./config";

export const publicClient = createPublicClient({
  chain: CHAIN,
  transport: http(RPC_URL),
});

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

const SIGNER_KEY = "esusu.signer"; // "demo" | "metamask"

export const signerType = (): "demo" | "metamask" =>
  localStorage.getItem(SIGNER_KEY) === "metamask" ? "metamask" : "demo";

export function chooseSigner(type: "demo" | "metamask") {
  localStorage.setItem(SIGNER_KEY, type);
  window.location.reload(); // rebuild the wallet with the new signer
}

async function getOwner() {
  const eth = (window as unknown as { ethereum?: EIP1193Provider }).ethereum;
  if (signerType() === "metamask" && eth) {
    const [account] = (await eth.request({
      method: "eth_requestAccounts",
    })) as Address[];
    return createWalletClient({
      account,
      chain: CHAIN,
      transport: custom(eth),
    });
  }
  return getDemoOwner();
}

async function build() {
  const bundlerUrl = `${window.location.origin}/api/bundler`; // our server proxy, not Pimlico directly
  const pimlico = createPimlicoClient({
    transport: http(bundlerUrl),
    entryPoint,
  });
  const account = await toSimpleSmartAccount({
    client: publicClient,
    owner: await getOwner(),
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
      estimateFeesPerGas: async () =>
        (await pimlico.getUserOperationGasPrice()).fast,
    },
  });
}

let cached: ReturnType<typeof build> | undefined;
export const smartClient = () => {
  cached ??= build().catch((e) => {
    cached = undefined;
    throw e;
  });
  return cached;
};
