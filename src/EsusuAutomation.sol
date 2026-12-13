// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {
    AutomationCompatibleInterface
} from "@chainlink/contracts/src/v0.8/automation/interfaces/AutomationCompatibleInterface.sol";
import {IEsusuHub} from "./interfaces/IEsusuHub.sol";

/// @title EsusuAutomation
/// @notice Chainlink Automation target: finds pools whose cycle is over and funded, then settles them.
contract EsusuAutomation is AutomationCompatibleInterface {
    IEsusuHub public immutable HUB;

    uint256 public constant SCAN_LIMIT = 100; // pools inspected per check
    uint256 public constant MAX_BATCH = 10; // pools settled per upkeep

    event CycleAutoSettled(uint256 indexed poolId);
    event SettleFailed(uint256 indexed poolId);

    error ZeroAddress();
    error BatchTooLarge();

    constructor(address hub) {
        if (hub == address(0)) revert ZeroAddress();
        HUB = IEsusuHub(hub);
    }

    /// @dev Runs off-chain (simulated by Chainlink nodes). `checkData` may hold a start pool ID,
    ///      so several upkeeps can each cover a different range as the protocol grows.
    function checkUpkeep(bytes calldata checkData)
        external
        view
        override
        returns (bool upkeepNeeded, bytes memory performData)
    {
        uint256 start = checkData.length == 32 ? abi.decode(checkData, (uint256)) : 1;
        if (start == 0) start = 1;

        uint256 end = start + SCAN_LIMIT - 1;
        uint256 total = HUB.poolCount();
        if (end > total) end = total;

        uint256[] memory due = new uint256[](MAX_BATCH);
        uint256 n;
        for (uint256 id = start; id <= end && n < MAX_BATCH; ++id) {
            if (HUB.canSettle(id)) due[n++] = id;
        }
        if (n == 0) return (false, "");

        assembly ("memory-safe") {
            mstore(due, n) // shrink array to its real length
        }
        return (true, abi.encode(due));
    }

    /// @dev Runs on-chain. Never trusts `performData`: every pool is re-checked, and one failing
    ///      pool can't block the others.
    function performUpkeep(bytes calldata performData) external override {
        uint256[] memory ids = abi.decode(performData, (uint256[]));
        if (ids.length > MAX_BATCH) revert BatchTooLarge();

        for (uint256 i; i < ids.length; ++i) {
            if (!HUB.canSettle(ids[i])) continue;

            try HUB.settleCycle(ids[i]) {
                emit CycleAutoSettled(ids[i]);
            } catch {
                emit SettleFailed(ids[i]);
            }
        }
    }
}
