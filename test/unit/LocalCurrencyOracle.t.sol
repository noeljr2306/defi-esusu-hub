// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {LocalCurrencyOracle} from "../../src/LocalCurrencyOracle.sol";
import {MockPriceFeed} from "../mocks/MockPriceFeed.sol";

contract LocalCurrencyOracleTest is Test {
    MockPriceFeed feed;
    LocalCurrencyOracle oracle;
    uint256 constant MAX_STALENESS = 25 hours;

    function setUp() public {
        feed = new MockPriceFeed(8);
        feed.setAnswer(65_000); // 1 NGN = $0.00065
        oracle = new LocalCurrencyOracle(address(feed), MAX_STALENESS);
    }

    function test_Rate() public view {
        (uint256 price, uint8 d) = oracle.rate();
        assertEq(price, 65_000);
        assertEq(uint256(d), 8);
    }

    function test_UsdToLocal() public view {
        // 30 USDC (6 decimals) -> ~46,153.846153 NGN (6 decimals)
        assertEq(oracle.usdToLocal(30e6), 46_153_846_153);
    }

    function test_LocalToUsd() public view {
        assertEq(oracle.localToUsd(46_153_846_153), 29_999_999); // rounds down by 1 unit
    }

    function test_RevertWhen_PriceIsStale() public {
        vm.warp(block.timestamp + MAX_STALENESS + 1);
        vm.expectRevert(LocalCurrencyOracle.StalePrice.selector);
        oracle.usdToLocal(1e6);
    }

    function test_RevertWhen_PriceIsInvalid() public {
        feed.setAnswer(0);
        vm.expectRevert(LocalCurrencyOracle.InvalidPrice.selector);
        oracle.usdToLocal(1e6);

        feed.setAnswer(-1);
        vm.expectRevert(LocalCurrencyOracle.InvalidPrice.selector);
        oracle.usdToLocal(1e6);
    }

    function test_RevertWhen_FeedIsZeroAddress() public {
        vm.expectRevert(LocalCurrencyOracle.ZeroAddress.selector);
        new LocalCurrencyOracle(address(0), 1 hours);
    }
}
