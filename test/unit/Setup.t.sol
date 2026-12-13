// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IPool} from "@aave/core-v3/contracts/interfaces/IPool.sol";
import {
    AggregatorV3Interface
} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {
    AutomationCompatibleInterface
} from "@chainlink/contracts/src/v0.8/automation/interfaces/AutomationCompatibleInterface.sol";

/// @notice Phase 0 sanity check: every dependency resolves and compiles.
contract SetupTest is Test {
    function test_DependenciesResolve() public view {
        assertTrue(type(IERC20).interfaceId != bytes4(0));
        assertTrue(type(IPool).interfaceId != bytes4(0));
        assertTrue(type(AggregatorV3Interface).interfaceId != bytes4(0));
        assertTrue(type(AutomationCompatibleInterface).interfaceId != bytes4(0));
    }
}
