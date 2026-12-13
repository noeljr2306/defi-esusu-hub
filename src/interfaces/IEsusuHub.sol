// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EsusuTypes} from "../libraries/EsusuTypes.sol";

interface IEsusuHub {
    
    event PoolCreated(
        uint256 indexed poolId,
        address indexed creator,
        address token,
        uint96 contribution,
        uint32 cycleDuration,
        uint16 maxMembers
    );
    event MemberJoined(uint256 indexed poolId, address indexed member, uint16 memberCount);
    event PoolStarted(uint256 indexed poolId, uint40 startTime);
    event Contributed(
        uint256 indexed poolId, uint16 indexed cycle, address indexed member, uint256 amount
    );
    event CycleSettled(
        uint256 indexed poolId,
        uint16 indexed cycle,
        address indexed recipient,
        uint256 pot,
        uint256 yieldEarned
    );

    error NotMember();
    error AlreadyContributed();
    error CycleNotEnded();
    error CycleNotFunded();

    function contribute(uint256 poolId) external;
    function settleCycle(uint256 poolId) external;
    function hasContributed(uint256 poolId, address account) external view returns (bool);
    function poolBalance(uint256 poolId) external view returns (uint256);
    error InvalidToken();
    error InvalidContribution();
    error InvalidCycleDuration();
    error InvalidMemberLimit();
    error PoolNotFound();
    error PoolNotOpen();
    error PoolNotActive();
    error AlreadyMember();

    function createPool(address token, uint96 contribution, uint32 cycleDuration, uint16 maxMembers)
        external
        returns (uint256 poolId);

    function joinPool(uint256 poolId) external;

    function getPool(uint256 poolId) external view returns (EsusuTypes.Pool memory);
    function getMembers(uint256 poolId) external view returns (address[] memory);
    function isMember(uint256 poolId, address account) external view returns (bool);
    function currentRecipient(uint256 poolId) external view returns (address);
    function cycleEndTime(uint256 poolId) external view returns (uint256);
    function potSize(uint256 poolId) external view returns (uint256);
    // ───────────── Phase 3 ─────────────
    function poolCount() external view returns (uint256);
    function canSettle(uint256 poolId) external view returns (bool);
}
