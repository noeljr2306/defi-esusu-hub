// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IEsusuHub} from "./interfaces/IEsusuHub.sol";
import {IYieldRouter} from "./interfaces/IYieldRouter.sol";
import {AaveYieldRouter} from "./AaveYieldRouter.sol";
import {EsusuTypes} from "./libraries/EsusuTypes.sol";

/// @title EsusuHub
/// @notice Singleton registry of rotating-savings pools. Contributions earn yield on Aave V3.
contract EsusuHub is IEsusuHub, ReentrancyGuard {
    using SafeERC20 for IERC20;

    uint16 public constant MIN_MEMBERS = 2;
    uint16 public constant MAX_MEMBERS = 50;
    uint32 public constant MIN_CYCLE_DURATION = 1 hours;

    IYieldRouter public immutable yieldRouter;

    uint256 public override poolCount;

    mapping(uint256 poolId => EsusuTypes.Pool) private _pools;
    mapping(uint256 poolId => address[]) private _members; // index = payout order
    mapping(uint256 poolId => mapping(address => bool)) private _isMember;

    // Phase 2
    mapping(uint256 poolId => uint16) private _paidCount;
    mapping(uint256 poolId => mapping(uint256 cycle => mapping(address => bool))) private _hasPaid;

    modifier poolExists(uint256 poolId) {
        if (poolId == 0 || poolId > poolCount) revert PoolNotFound();
        _;
    }

    constructor(address aavePool) {
        yieldRouter = new AaveYieldRouter(aavePool, address(this));
    }

    // ───────────── Pool lifecycle (Phase 1) ─────────────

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

    // ───────────── Money flow (Phase 2) ─────────────

    /// @notice Pay this cycle's contribution. Funds go straight to Aave to earn yield.
    function contribute(uint256 poolId) external nonReentrant poolExists(poolId) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Active) revert PoolNotActive();
        if (!_isMember[poolId][msg.sender]) revert NotMember();

        uint16 cycle = p.currentCycle;
        if (_hasPaid[poolId][cycle][msg.sender]) revert AlreadyContributed();

        // effects
        _hasPaid[poolId][cycle][msg.sender] = true;
        _paidCount[poolId]++;

        // interactions
        uint256 amount = p.contribution;
        IERC20(p.token).safeTransferFrom(msg.sender, address(yieldRouter), amount);
        yieldRouter.deposit(poolId, p.token, amount);

        emit Contributed(poolId, cycle, msg.sender, amount);
    }

    /// @notice Pays the current recipient (pot + yield) and rotates to the next cycle.
    /// @dev Permissionless on purpose: Chainlink Automation will call this in Phase 3.
    function settleCycle(uint256 poolId) external nonReentrant poolExists(poolId) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Active) revert PoolNotActive();
        // block.timestamp is only used to gate cycle end; a few seconds of validator manipulation
        // cannot move funds between participants.
        // forge-lint: disable-next-line(block-timestamp)
        if (block.timestamp < _cycleEnd(p)) revert CycleNotEnded();
        if (_paidCount[poolId] != p.memberCount) revert CycleNotFunded();

        uint16 cycle = p.currentCycle;
        address recipient = _members[poolId][cycle];

        // effects
        _paidCount[poolId] = 0;
        if (cycle + 1 == p.maxMembers) {
            p.status = EsusuTypes.Status.Completed;
        } else {
            p.currentCycle = cycle + 1;
        }

        // interactions
        uint256 paidOut = yieldRouter.withdrawAll(poolId, p.token, recipient);
        uint256 pot = uint256(p.contribution) * p.maxMembers;

        emit CycleSettled(poolId, cycle, recipient, pot, paidOut > pot ? paidOut - pot : 0);
    }

    // ───────────── Views ─────────────

    function getPool(uint256 poolId)
        external
        view
        poolExists(poolId)
        returns (EsusuTypes.Pool memory)
    {
        return _pools[poolId];
    }

    function getMembers(uint256 poolId)
        external
        view
        poolExists(poolId)
        returns (address[] memory)
    {
        return _members[poolId];
    }

    function isMember(uint256 poolId, address account) external view returns (bool) {
        return _isMember[poolId][account];
    }

    function hasContributed(uint256 poolId, address account)
        external
        view
        poolExists(poolId)
        returns (bool)
    {
        return _hasPaid[poolId][_pools[poolId].currentCycle][account];
    }

    /// @notice Live value of the pool's funds in Aave (contributions + yield so far).
    function poolBalance(uint256 poolId) external view poolExists(poolId) returns (uint256) {
        return yieldRouter.balanceOf(poolId, _pools[poolId].token);
    }

    /// @notice True when a pool is ready to pay out. Chainlink Automation polls this.
    function canSettle(uint256 poolId) external view returns (bool) {
        if (poolId == 0 || poolId > poolCount) return false;
        EsusuTypes.Pool storage p = _pools[poolId];
        return p.status == EsusuTypes.Status.Active
            // block.timestamp is only used to gate cycle end; a few seconds of validator manipulation
            // cannot move funds between participants.
            // forge-lint: disable-next-line(block-timestamp)
            && block.timestamp >= _cycleEnd(p) && _paidCount[poolId] == p.memberCount;
    }

    function currentRecipient(uint256 poolId) external view poolExists(poolId) returns (address) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Active) revert PoolNotActive();
        return _members[poolId][p.currentCycle];
    }

    function cycleEndTime(uint256 poolId) external view poolExists(poolId) returns (uint256) {
        EsusuTypes.Pool storage p = _pools[poolId];
        if (p.status != EsusuTypes.Status.Active) revert PoolNotActive();
        return _cycleEnd(p);
    }

    function potSize(uint256 poolId) external view poolExists(poolId) returns (uint256) {
        EsusuTypes.Pool storage p = _pools[poolId];
        return uint256(p.contribution) * p.maxMembers;
    }

    // ───────────── Internals ─────────────

    function _cycleEnd(EsusuTypes.Pool storage p) private view returns (uint256) {
        return uint256(p.startTime) + (uint256(p.currentCycle) + 1) * p.cycleDuration;
    }

    function _addMember(uint256 poolId, EsusuTypes.Pool storage p, address member) private {
        _members[poolId].push(member);
        _isMember[poolId][member] = true;

        uint16 count = ++p.memberCount;
        emit MemberJoined(poolId, member, count);

        if (count == p.maxMembers) {
            p.status = EsusuTypes.Status.Active;
            p.startTime = uint40(block.timestamp);
            emit PoolStarted(poolId, p.startTime);
        }
    }
}
