// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {EsusuHub} from "../src/EsusuHub.sol";
import {EsusuAutomation} from "../src/EsusuAutomation.sol";
import {MockERC20} from "../test/mocks/MockERC20.sol";
import {MockAavePool} from "../test/mocks/MockAavePool.sol";

/// @notice Self-contained Sepolia demo: mock USDC + mock Aave pool + hub + automation.
contract DeployDemo is Script {
    function run() external {
        vm.startBroadcast(vm.envUint("PRIVATE_KEY"));
        MockERC20 usdc = new MockERC20();
        MockAavePool aave = new MockAavePool();
        EsusuHub hub = new EsusuHub(address(aave));
        EsusuAutomation automation = new EsusuAutomation(address(hub));
        vm.stopBroadcast();

        console2.log("Mock USDC:       ", address(usdc));
        console2.log("Mock Aave pool:  ", address(aave));
        console2.log("EsusuHub:        ", address(hub));
        console2.log("EsusuAutomation: ", address(automation));
    }
}
