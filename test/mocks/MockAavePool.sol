// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IAaveV3Pool} from "../../src/interfaces/IAaveV3Pool.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @notice Fake Aave pool. Tests raise `index` and mint extra tokens here to simulate interest.
contract MockAavePool is IAaveV3Pool {
    uint256 public index = 1e27;
    using SafeERC20 for IERC20;

    function setIndex(uint256 newIndex) external {
        index = newIndex;
    }

    function supply(address asset, uint256 amount, address, uint16) external {
        IERC20(asset).safeTransferFrom(msg.sender, address(this), amount);
    }

    function withdraw(address asset, uint256 amount, address to) external returns (uint256) {
        IERC20(asset).safeTransfer(to, amount);
        return amount;
    }

    function getReserveNormalizedIncome(address) external view returns (uint256) {
        return index;
    }
}
