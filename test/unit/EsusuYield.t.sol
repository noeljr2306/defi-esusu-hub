// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EsusuHub} from "../../src/EsusuHub.sol";
import {IEsusuHub} from "../../src/interfaces/IEsusuHub.sol";
import {EsusuTypes} from "../../src/libraries/EsusuTypes.sol";
import {MockERC20} from "../mocks/MockERC20.sol";
import {MockAavePool} from "../mocks/MockAavePool.sol";

contract EsusuYieldTest is Test {
    MockERC20 usdc;
    MockAavePool aave;
    EsusuHub hub;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address carol = makeAddr("carol");
    address dave = makeAddr("dave");

    uint96 constant C = 10e6; // 10 USDC
    uint32 constant CYCLE = 7 days;
    uint256 constant START_BAL = 100e6;
    uint256 id;

    function setUp() public {
        usdc = new MockERC20();
        aave = new MockAavePool();
        hub = new EsusuHub(address(aave));

        address[3] memory members = [alice, bob, carol];
        for (uint256 i; i < 3; ++i) {
            usdc.mint(members[i], START_BAL);
            vm.prank(members[i]);
            usdc.approve(address(hub), type(uint256).max);
        }

        vm.prank(alice);
        id = hub.createPool(address(usdc), C, CYCLE, 3);
        vm.prank(bob);
        hub.joinPool(id);
        vm.prank(carol);
        hub.joinPool(id);
    }

    function _contribute(address who) internal {
        vm.prank(who);
        hub.contribute(id);
    }

    function _everyoneContributes() internal {
        _contribute(alice);
        _contribute(bob);
        _contribute(carol);
    }

    function test_Contribute_RoutesFundsToAave() public {
        _contribute(alice);

        assertEq(usdc.balanceOf(address(aave)), C);
        assertEq(usdc.balanceOf(address(hub)), 0);
        assertEq(usdc.balanceOf(alice), START_BAL - C);
        assertEq(hub.poolBalance(id), C);
        assertTrue(hub.hasContributed(id, alice));
        assertFalse(hub.hasContributed(id, bob));
    }

    function test_RevertWhen_ContributingTwice() public {
        _contribute(alice);
        vm.expectRevert(IEsusuHub.AlreadyContributed.selector);
        _contribute(alice);
    }

    function test_RevertWhen_NonMemberContributes() public {
        vm.expectRevert(IEsusuHub.NotMember.selector);
        _contribute(dave);
    }

    function test_SettleCycle_PaysRecipientPotPlusYield() public {
        _everyoneContributes();

        // Simulate 1% interest: Aave's index rises and the pool holds the extra tokens.
        aave.setIndex(1.01e27);
        usdc.mint(address(aave), 0.3e6);

        vm.warp(block.timestamp + CYCLE);
        hub.settleCycle(id);

        // alice: 100 - 10 contribution + 30 pot + 0.3 yield
        assertEq(usdc.balanceOf(alice), 120_300_000);
        assertEq(hub.currentRecipient(id), bob);
        assertEq(hub.poolBalance(id), 0);
    }

    function test_RevertWhen_SettlingBeforeCycleEnds() public {
        _everyoneContributes();
        vm.expectRevert(IEsusuHub.CycleNotEnded.selector);
        hub.settleCycle(id);
    }

    function test_RevertWhen_CycleNotFullyFunded() public {
        _contribute(alice);
        vm.warp(block.timestamp + CYCLE);
        vm.expectRevert(IEsusuHub.CycleNotFunded.selector);
        hub.settleCycle(id);
    }

    function test_FullRotation_CompletesPool() public {
        for (uint256 i; i < 3; ++i) {
            _everyoneContributes();
            vm.warp(block.timestamp + CYCLE);
            hub.settleCycle(id);
        }

        assertEq(uint8(hub.getPool(id).status), uint8(EsusuTypes.Status.Completed));
        // With zero yield everyone paid 30 and received 30, so everyone is back to 100.
        assertEq(usdc.balanceOf(alice), START_BAL);
        assertEq(usdc.balanceOf(bob), START_BAL);
        assertEq(usdc.balanceOf(carol), START_BAL);
        assertEq(usdc.balanceOf(address(aave)), 0);
    }
}
