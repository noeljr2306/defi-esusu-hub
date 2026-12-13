// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Anything that can park pool funds somewhere productive and track each pool's share.
interface IYieldRouter {
    error NotHub();
    error ZeroAmount();
    error ZeroAddress();

    function deposit(uint256 poolId, address token, uint256 amount) external;
    function withdrawAll(uint256 poolId, address token, address to)
        external
        returns (uint256 amountOut);
    function balanceOf(uint256 poolId, address token) external view returns (uint256);
}
