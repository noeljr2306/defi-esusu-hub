// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EsusuTypes} from "../libraries/EsusuTypes.sol";

interface IEsusuHub {
    // ───────────── Events ─────────────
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

    // ───────────── Errors ─────────────
    error InvalidToken();
    error InvalidContribution();
    error InvalidCycleDuration();
    error InvalidMemberLimit();
    error PoolNotFound();
    error PoolNotOpen();
    error PoolNotActive();
    error AlreadyMember();

    // ───────────── Actions ─────────────
    function createPool(address token, uint96 contribution, uint32 cycleDuration, uint16 maxMembers)
        external
        returns (uint256 poolId);

    function joinPool(uint256 poolId) external;

    // ───────────── Views ─────────────
    function getPool(uint256 poolId) external view returns (EsusuTypes.Pool memory);
    function getMembers(uint256 poolId) external view returns (address[] memory);
    function isMember(uint256 poolId, address account) external view returns (bool);
    function currentRecipient(uint256 poolId) external view returns (address);
    function cycleEndTime(uint256 poolId) external view returns (uint256);
    function potSize(uint256 poolId) external view returns (uint256);
}