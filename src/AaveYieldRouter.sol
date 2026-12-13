// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IAaveV3Pool} from "./interfaces/IAaveV3Pool.sol";
import {IYieldRouter} from "./interfaces/IYieldRouter.sol";
import {RayMath} from "./libraries/RayMath.sol";

/// @title AaveYieldRouter
/// @notice Supplies pool funds to Aave V3 and tracks each pool's share with "scaled" balances,
///         the same trick aTokens use, so yield accrues automatically without any loops.
contract AaveYieldRouter is IYieldRouter {
    using SafeERC20 for IERC20;
    using RayMath for uint256;

    IAaveV3Pool public immutable AAVE_POOL;
    address public immutable HUB;

    /// @dev poolId => balance divided by Aave's liquidity index at deposit time.
    mapping(uint256 poolId => uint256) private _scaled;

    modifier onlyHub() {
        if (msg.sender != HUB) revert NotHub();
        _;
    }

    constructor(address aavePool, address hub) {
        if (aavePool == address(0) || hub == address(0)) revert ZeroAddress();
        AAVE_POOL = IAaveV3Pool(aavePool);
        HUB = hub;
    }

    /// @dev Hub must transfer `amount` of `token` to this router before calling.
    function deposit(uint256 poolId, address token, uint256 amount) external onlyHub {
        if (amount == 0) revert ZeroAmount();

        _scaled[poolId] += amount.rayDiv(AAVE_POOL.getReserveNormalizedIncome(token));

        IERC20(token).forceApprove(address(AAVE_POOL), amount);
        AAVE_POOL.supply(token, amount, address(this), 0);
    }

    /// @notice Withdraws a pool's entire balance (principal + yield) straight to `to`.
    function withdrawAll(uint256 poolId, address token, address to)
        external
        onlyHub
        returns (uint256 amountOut)
    {
        uint256 scaled = _scaled[poolId];
        if (scaled == 0) return 0;

        _scaled[poolId] = 0;
        amountOut = scaled.rayMul(AAVE_POOL.getReserveNormalizedIncome(token));
        AAVE_POOL.withdraw(token, amountOut, to);
    }

    function balanceOf(uint256 poolId, address token) external view returns (uint256) {
        return _scaled[poolId].rayMul(AAVE_POOL.getReserveNormalizedIncome(token));
    }
}
