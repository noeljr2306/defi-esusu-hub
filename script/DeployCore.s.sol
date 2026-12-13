// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {EsusuHub} from "../src/EsusuHub.sol";
import {EsusuAutomation} from "../src/EsusuAutomation.sol";

contract DeployCore is Script {
    function run() external {
        address aavePool = vm.envAddress("AAVE_POOL");

        vm.startBroadcast(vm.envUint("PRIVATE_KEY"));
        EsusuHub hub = new EsusuHub(aavePool);
        EsusuAutomation automation = new EsusuAutomation(address(hub));
        vm.stopBroadcast();

        console2.log("EsusuHub:        ", address(hub));
        console2.log("EsusuAutomation: ", address(automation));
    }
}
