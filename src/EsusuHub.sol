// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IEsusuHub} from "./interfaces/IEsusuHub.sol";
import {EsusuTypes} from "./libraries/EsusuTypes.sol";

/// @title EsusuHub
/// @notice Singleton registry of rotating-savings pools. Phase 1: structure, membership, cycle state.
contract EsusuHub is IEsusuHub {
    uint16 public constant MIN_MEMBERS = 2;
    uint16 public constant MAX_MEMBERS = 50;
    uint32 public constant MIN_CYCLE_DURATION = 1 hours;

    uint256 public poolCount;

    mapping(uint256 poolId => EsusuTypes.Pool) private _pools;
    mapping(uint256 poolId => address[]) private _members; // index = payout order
    mapping(uint256 poolId => mapping(address => bool)) private _isMember;

    modifier poolExists(uint256 poolId) {
        if (poolId == 0 || poolId > poolCount) revert PoolNotFound();
        _;
    }

    // ───────────── Actions ─────────────

    function createPool(address token, uint96 contribution, uint32 cycleDuration, uint16 maxMembers)
        external
        returns (uint256 poolId)
    {
        if (token == address(0)) revert InvalidToken();
        if (contribution == 0) revert InvalidContribution();
        if (cycleDuration < MIN_CYCLE_DURATION) revert InvalidCycleDuration();
        if (maxMembers < MIN_MEMBERS || maxMembers > MAX_MEMBERS) revert InvalidMemberLimit();

        poolId = ++poolCount;

        EsusuTypes.Pool storage p = _pools[poolId];
        p.token = token;
        p.contribution = contribution;
        p.creator = msg.sender;
        p.cycleDuration = cycleDuration;
        p.maxMembers = maxMembers;

        emit PoolCreated(poolId, msg.sender, token, contribution, cycleDuration, maxMembers);

        _addMember(poolId, p, msg.sender); // creator takes slot #1
    }

    function joinPool(uint256 poolId) external poolExists(poolId) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Open) revert PoolNotOpen();
        if (_isMember[poolId][msg.sender]) revert AlreadyMember();

        _addMember(poolId, p, msg.sender);
    }

    // ───────────── Views ─────────────

    function getPool(uint256 poolId) external view poolExists(poolId) returns (EsusuTypes.Pool memory) {
        return _pools[poolId];
    }

    function getMembers(uint256 poolId) external view poolExists(poolId) returns (address[] memory) {
        return _members[poolId];
    }

    function isMember(uint256 poolId, address account) external view returns (bool) {
        return _isMember[poolId][account];
    }

    /// @notice Who receives the pot this cycle.
    function currentRecipient(uint256 poolId) external view poolExists(poolId) returns (address) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Active) revert PoolNotActive();
        return _members[poolId][p.currentCycle];
    }

    /// @notice Timestamp when the current cycle closes (Chainlink Automation will key off this in Phase 3).
    function cycleEndTime(uint256 poolId) external view poolExists(poolId) returns (uint256) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Active) revert PoolNotActive();
        return uint256(p.startTime) + (uint256(p.currentCycle) + 1) * p.cycleDuration;
    }

    /// @notice Total paid out per cycle once every member has contributed.
    function potSize(uint256 poolId) external view poolExists(poolId) returns (uint256) {
        EsusuTypes.Pool storage p = _pools[poolId];
        return uint256(p.contribution) * p.maxMembers;
    }

    // ───────────── Internals ─────────────

    function _addMember(uint256 poolId, EsusuTypes.Pool storage p, address member) private {
        _members[poolId].push(member);
        _isMember[poolId][member] = true;

        uint16 count = ++p.memberCount;
        emit MemberJoined(poolId, member, count);

        // Pool auto-starts the moment the last seat is filled.
        if (count == p.maxMembers) {
            p.status = EsusuTypes.Status.Active;
            p.startTime = uint40(block.timestamp);
            emit PoolStarted(poolId, p.startTime);
        }
    }
}