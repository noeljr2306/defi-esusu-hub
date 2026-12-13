// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {EsusuHub} from "../src/EsusuHub.sol";
import {LocalCurrencyOracle} from "../src/LocalCurrencyOracle.sol";
import {EsusuAutomation} from "../src/EsusuAutomation.sol";

contract Deploy is Script {
    function run() external {
        address aavePool = vm.envAddress("AAVE_POOL");
        address feed = vm.envAddress("LOCAL_CURRENCY_FEED");
        uint256 maxStale = vm.envOr("FEED_MAX_STALENESS", uint256(25 hours));

        vm.startBroadcast(vm.envUint("PRIVATE_KEY"));
        EsusuHub hub = new EsusuHub(aavePool);
        LocalCurrencyOracle oracle = new LocalCurrencyOracle(feed, maxStale);
        EsusuAutomation automation = new EsusuAutomation(address(hub));
        vm.stopBroadcast();

        console2.log("EsusuHub:            ", address(hub));
        console2.log("LocalCurrencyOracle: ", address(oracle));
        console2.log("EsusuAutomation:     ", address(automation));
    }
}
