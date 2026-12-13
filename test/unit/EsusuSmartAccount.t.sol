// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EsusuHub} from "../../src/EsusuHub.sol";
import {IEsusuHub} from "../../src/interfaces/IEsusuHub.sol";
import {MockERC20} from "../mocks/MockERC20.sol";
import {MockAavePool} from "../mocks/MockAavePool.sol";
import {MockSmartAccount} from "../mocks/MockSmartAccount.sol";

/// @notice Proves the hub works for smart-contract wallets that hold stablecoins but zero ETH.
contract EsusuSmartAccountTest is Test {
    MockERC20 usdc;
    EsusuHub hub;
    MockSmartAccount acctA;
    MockSmartAccount acctB;

    uint96 constant C = 10e6;
    uint32 constant CYCLE = 7 days;
    uint256 constant START_BAL = 100e6;

    function setUp() public {
        usdc = new MockERC20();
        hub = new EsusuHub(address(new MockAavePool()));
        acctA = new MockSmartAccount();
        acctB = new MockSmartAccount();
        usdc.mint(address(acctA), START_BAL);
        usdc.mint(address(acctB), START_BAL);
    }

    function _single(MockSmartAccount acct, address target, bytes memory data) internal {
        MockSmartAccount.Call[] memory calls = new MockSmartAccount.Call[](1);
        calls[0] = MockSmartAccount.Call(target, data);
        acct.executeBatch(calls);
    }

    /// @dev One "tap": exact-amount approval and contribution in a single atomic batch.
    function _approveAndContribute(MockSmartAccount acct, uint256 id) internal {
        MockSmartAccount.Call[] memory calls = new MockSmartAccount.Call[](2);
        calls[0] =
            MockSmartAccount.Call(address(usdc), abi.encodeCall(usdc.approve, (address(hub), C)));
        calls[1] = MockSmartAccount.Call(address(hub), abi.encodeCall(hub.contribute, (id)));
        acct.executeBatch(calls);
    }

    function test_SmartAccounts_SaveAndGetPaidWithZeroEth() public {
        _single(acctA, address(hub), abi.encodeCall(hub.createPool, (address(usdc), C, CYCLE, 2)));
        _single(acctB, address(hub), abi.encodeCall(hub.joinPool, (1)));

        _approveAndContribute(acctA, 1);
        _approveAndContribute(acctB, 1);
        assertTrue(hub.hasContributed(1, address(acctA)));

        vm.warp(block.timestamp + CYCLE);
        hub.settleCycle(1); // anyone (Chainlink, a bot, a user) can trigger it

        assertEq(usdc.balanceOf(address(acctA)), START_BAL - C + 2 * C);
        assertEq(address(acctA).balance, 0);
        assertEq(address(acctB).balance, 0);
    }

    function test_Batch_IsAtomic() public {
        _single(acctA, address(hub), abi.encodeCall(hub.createPool, (address(usdc), C, CYCLE, 2)));
        _single(acctB, address(hub), abi.encodeCall(hub.joinPool, (1)));
        _approveAndContribute(acctA, 1);

        // Second attempt fails on contribute(), so the approval inside the batch must roll back too.
        vm.expectRevert(IEsusuHub.AlreadyContributed.selector);
        _approveAndContribute(acctA, 1);
        assertEq(usdc.allowance(address(acctA), address(hub)), 0);
    }
}
