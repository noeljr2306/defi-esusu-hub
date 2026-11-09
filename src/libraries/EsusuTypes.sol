// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Shared data shapes for the Esusu protocol.
library EsusuTypes {
    enum Status {
        Open,       // accepting members
        Active,     // full, cycles are rotating
        Completed   // every member has received a payout
    }

    /// @dev Packed to 3 storage slots.
    struct Pool {
        address token;          // stablecoin used for contributions (wired up in Phase 2)
        uint96 contribution;    // amount each member pays per cycle (token decimals)
        address creator;
        uint32 cycleDuration;   // seconds per cycle
        uint16 maxMembers;
        uint16 memberCount;
        uint16 currentCycle;    // 0-indexed round; also the payout index
        Status status;
        uint40 startTime;       // set when the pool fills
    }
}