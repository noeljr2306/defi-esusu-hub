// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EsusuHub} from "../../src/EsusuHub.sol";
import {EsusuAutomation} from "../../src/EsusuAutomation.sol";
import {MockERC20} from "../mocks/MockERC20.sol";
import {MockAavePool} from "../mocks/MockAavePool.sol";

contract EsusuAutomationTest is Test {
    MockERC20 usdc;
    EsusuHub hub;
    EsusuAutomation automation;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address carol = makeAddr("carol");

    uint96 constant C = 10e6;
    uint32 constant CYCLE = 7 days;
    uint256 constant START_BAL = 100e6;

    function setUp() public {
        usdc = new MockERC20();
        hub = new EsusuHub(address(new MockAavePool()));
        automation = new EsusuAutomation(address(hub));

        address[3] memory users = [alice, bob, carol];
        for (uint256 i; i < 3; ++i) {
            usdc.mint(users[i], START_BAL);
            vm.prank(users[i]);
            usdc.approve(address(hub), type(uint256).max);
        }
    }

    /// @dev Creates a 2-member pool and funds the first cycle.
    function _fundedPool(address a, address b) internal returns (uint256 id) {
        vm.prank(a);
        id = hub.createPool(address(usdc), C, CYCLE, 2);
        vm.prank(b);
        hub.joinPool(id);
        vm.prank(a);
        hub.contribute(id);
        vm.prank(b);
        hub.contribute(id);
    }

    function test_CheckUpkeep_FalseWhenNothingDue() public {
        _fundedPool(alice, bob); // funded, but the cycle hasn't ended yet
        (bool needed,) = automation.checkUpkeep("");
        assertFalse(needed);
    }

    function test_CheckUpkeep_FindsDuePool() public {
        uint256 id = _fundedPool(alice, bob);
        vm.warp(block.timestamp + CYCLE);

        (bool needed, bytes memory data) = automation.checkUpkeep("");
        uint256[] memory ids = abi.decode(data, (uint256[]));

        assertTrue(needed);
        assertEq(ids.length, 1);
        assertEq(ids[0], id);
    }

    function test_PerformUpkeep_SettlesAndPaysRecipient() public {
        uint256 id = _fundedPool(alice, bob);
        vm.warp(block.timestamp + CYCLE);

        (, bytes memory data) = automation.checkUpkeep("");
        automation.performUpkeep(data);

        // alice paid 10 and received the 20 pot
        assertEq(usdc.balanceOf(alice), START_BAL - C + 2 * C);
        assertEq(hub.currentRecipient(id), bob);
    }

    function test_PerformUpkeep_IgnoresPoolsNotReady() public {
        uint256 id = _fundedPool(alice, bob); // cycle not over
        uint256[] memory ids = new uint256[](1);
        ids[0] = id;

        automation.performUpkeep(abi.encode(ids)); // must not revert or pay anyone

        assertEq(usdc.balanceOf(alice), START_BAL - C);
        assertEq(uint256(hub.getPool(id).currentCycle), 0);
    }

    function test_PerformUpkeep_SettlesSeveralPoolsInOneBatch() public {
        uint256 p1 = _fundedPool(alice, bob);
        uint256 p2 = _fundedPool(carol, bob);
        vm.warp(block.timestamp + CYCLE);

        (bool needed, bytes memory data) = automation.checkUpkeep("");
        assertTrue(needed);
        automation.performUpkeep(data);

        assertEq(uint256(hub.getPool(p1).currentCycle), 1);
        assertEq(uint256(hub.getPool(p2).currentCycle), 1);
    }

    function test_CheckUpkeep_RespectsStartIdInCheckData() public {
        _fundedPool(alice, bob);
        uint256 p2 = _fundedPool(carol, bob);
        vm.warp(block.timestamp + CYCLE);

        (, bytes memory data) = automation.checkUpkeep(abi.encode(uint256(2)));
        uint256[] memory ids = abi.decode(data, (uint256[]));

        assertEq(ids.length, 1);
        assertEq(ids[0], p2);
    }

    function test_RevertWhen_BatchTooLarge() public {
        vm.expectRevert(EsusuAutomation.BatchTooLarge.selector);
        automation.performUpkeep(abi.encode(new uint256[](11)));
    }
}
