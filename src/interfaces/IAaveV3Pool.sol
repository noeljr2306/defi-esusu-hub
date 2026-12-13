// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice The three Aave V3 Pool functions we need. Signatures match Aave's `IPool` exactly.
interface IAaveV3Pool {
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
    function getReserveNormalizedIncome(address asset) external view returns (uint256);
}
