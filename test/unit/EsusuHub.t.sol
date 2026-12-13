// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EsusuHub} from "../../src/EsusuHub.sol";
import {IEsusuHub} from "../../src/interfaces/IEsusuHub.sol";
import {EsusuTypes} from "../../src/libraries/EsusuTypes.sol";
import {MockAavePool} from "../mocks/MockAavePool.sol";

contract EsusuHubTest is Test {
    EsusuHub hub;

    address token = makeAddr("usdc");
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address carol = makeAddr("carol");

    uint96 constant CONTRIBUTION = 10e6; // 10 USDC (6 decimals)
    uint32 constant CYCLE = 7 days;

    function setUp() public {
        hub = new EsusuHub(address(new MockAavePool()));
    }

    function _create(address who, uint16 max) internal returns (uint256) {
        vm.prank(who);
        return hub.createPool(token, CONTRIBUTION, CYCLE, max);
    }

    function _join(address who, uint256 id) internal {
        vm.prank(who);
        hub.joinPool(id);
    }

    function test_CreatePool_CreatorBecomesFirstMember() public {
        uint256 id = _create(alice, 3);
        EsusuTypes.Pool memory p = hub.getPool(id);

        assertEq(id, 1);
        assertEq(uint256(p.memberCount), 1);
        assertEq(uint8(p.status), uint8(EsusuTypes.Status.Open));
        assertTrue(hub.isMember(id, alice));
    }

    function test_PoolActivatesWhenFull() public {
        uint256 id = _create(alice, 3);
        _join(bob, id);
        _join(carol, id);

        EsusuTypes.Pool memory p = hub.getPool(id);
        assertEq(uint8(p.status), uint8(EsusuTypes.Status.Active));
        assertEq(uint256(p.startTime), block.timestamp);
        assertEq(hub.currentRecipient(id), alice);
        assertEq(hub.cycleEndTime(id), block.timestamp + CYCLE);
        assertEq(hub.potSize(id), 30e6);
    }

    function test_PayoutOrderFollowsJoinOrder() public {
        uint256 id = _create(alice, 3);
        _join(bob, id);
        _join(carol, id);

        address[] memory members = hub.getMembers(id);
        assertEq(members[0], alice);
        assertEq(members[1], bob);
        assertEq(members[2], carol);
    }

    function test_RevertWhen_JoiningTwice() public {
        uint256 id = _create(alice, 3);
        vm.expectRevert(IEsusuHub.AlreadyMember.selector);
        _join(alice, id);
    }

    function test_RevertWhen_JoiningFullPool() public {
        uint256 id = _create(alice, 2);
        _join(bob, id); // pool is now Active
        vm.expectRevert(IEsusuHub.PoolNotOpen.selector);
        _join(carol, id);
    }

    function test_RevertWhen_PoolDoesNotExist() public {
        vm.expectRevert(IEsusuHub.PoolNotFound.selector);
        hub.getPool(99);
    }

    function test_RevertWhen_InvalidParams() public {
        vm.startPrank(alice);
        vm.expectRevert(IEsusuHub.InvalidToken.selector);
        hub.createPool(address(0), CONTRIBUTION, CYCLE, 3);

        vm.expectRevert(IEsusuHub.InvalidContribution.selector);
        hub.createPool(token, 0, CYCLE, 3);

        vm.expectRevert(IEsusuHub.InvalidCycleDuration.selector);
        hub.createPool(token, CONTRIBUTION, 1 minutes, 3);

        vm.expectRevert(IEsusuHub.InvalidMemberLimit.selector);
        hub.createPool(token, CONTRIBUTION, CYCLE, 1);
        vm.stopPrank();
    }

    function testFuzz_CreatePool_AnyValidMemberLimit(uint16 max) public {
        max = uint16(bound(max, 2, 50));
        uint256 id = _create(alice, max);
        assertEq(uint256(hub.getPool(id).maxMembers), uint256(max));
    }
}
