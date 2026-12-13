// SPDX-License-Identifier: MIT
pragma solidity >=0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {EsusuHub} from "../../src/EsusuHub.sol";

/// @dev Runs only when MAINNET_RPC_URL is set. Verify addresses in the Aave docs address book.
contract AaveForkTest is Test {
    address constant AAVE_POOL = 0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2; // Aave V3 Ethereum
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    uint96 constant C = 10e6;
    uint32 constant CYCLE = 7 days;

    function test_Fork_RecipientEarnsRealAaveYield() public {
        string memory rpc = vm.envOr("MAINNET_RPC_URL", string(""));
        if (bytes(rpc).length == 0) vm.skip(true);
        vm.createSelectFork(rpc);

        EsusuHub hub = new EsusuHub(AAVE_POOL);
        address[3] memory m = [makeAddr("alice"), makeAddr("bob"), makeAddr("carol")];

        for (uint256 i; i < 3; ++i) {
            deal(USDC, m[i], 100e6);
            vm.prank(m[i]);
            IERC20(USDC).approve(address(hub), type(uint256).max);
        }

        vm.prank(m[0]);
        uint256 id = hub.createPool(USDC, C, CYCLE, 3);
        vm.prank(m[1]);
        hub.joinPool(id);
        vm.prank(m[2]);
        hub.joinPool(id);

        for (uint256 i; i < 3; ++i) {
            vm.prank(m[i]);
            hub.contribute(id);
        }

        vm.warp(block.timestamp + CYCLE);
        hub.settleCycle(id);

        // alice paid 10, received 30 + real Aave interest, so she must be above 120.
        assertGt(IERC20(USDC).balanceOf(m[0]), 120e6);
    }
}
