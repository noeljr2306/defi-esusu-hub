// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice 27-decimal fixed-point math, the same rounding Aave uses for its aTokens.
library RayMath {
    uint256 internal constant RAY = 1e27;
    uint256 internal constant HALF_RAY = 0.5e27;

    function rayMul(uint256 a, uint256 b) internal pure returns (uint256) {
        return (a * b + HALF_RAY) / RAY;
    }

    function rayDiv(uint256 a, uint256 b) internal pure returns (uint256) {
        return (a * RAY + b / 2) / b;
    }
}
