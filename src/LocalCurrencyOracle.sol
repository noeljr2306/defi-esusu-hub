// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {
    AggregatorV3Interface
} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

/// @title LocalCurrencyOracle
/// @notice Converts dollar amounts to local currency (e.g. NGN) with a Chainlink "LOCAL/USD" feed.
/// @dev Feed answer = USD value of 1 unit of local currency (NGN/USD = 0.00065 means 1 NGN = $0.00065).
///      Results keep the same decimals as the input amount (6 for USDC), so the UI just divides by 1e6.
contract LocalCurrencyOracle {
    AggregatorV3Interface public immutable FEED;
    uint8 public immutable FEED_DECIMALS;
    uint256 public immutable MAX_STALENESS; // set slightly above the feed's heartbeat

    error ZeroAddress();
    error InvalidPrice();
    error StalePrice();

    constructor(address feed, uint256 maxStaleness) {
        if (feed == address(0)) revert ZeroAddress();
        FEED = AggregatorV3Interface(feed);
        FEED_DECIMALS = AggregatorV3Interface(feed).decimals();
        MAX_STALENESS = maxStaleness;
    }

    /// @notice Latest validated price and its decimals.
    function rate() public view returns (uint256 price, uint8 decimals) {
        (, int256 answer,, uint256 updatedAt,) = FEED.latestRoundData();
        if (answer <= 0) revert InvalidPrice();
        // block.timestamp is only used to gate cycle end; a few seconds of validator manipulation
        // cannot move funds between participants.
        // forge-lint: disable-next-line(block-timestamp)
        if (block.timestamp - updatedAt > MAX_STALENESS) revert StalePrice();
        // answer is guaranteed non-negative because InvalidPrice() reverts when answer <= 0.
        // forge-lint: disable-next-line(unsafe-typecast)
        return (uint256(answer), FEED_DECIMALS);
    }

    function usdToLocal(uint256 usdAmount) external view returns (uint256) {
        (uint256 price, uint8 d) = rate();
        return (usdAmount * 10 ** d) / price;
    }

    function localToUsd(uint256 localAmount) external view returns (uint256) {
        (uint256 price, uint8 d) = rate();
        return (localAmount * price) / 10 ** d;
    }
}
