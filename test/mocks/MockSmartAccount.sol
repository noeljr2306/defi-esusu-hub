// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal stand-in for an ERC-4337 smart account: runs several calls atomically.
/// @dev Test-only. A real account checks the owner's signature before executing.
contract MockSmartAccount {
    struct Call {
        address target;
        bytes data;
    }

    function executeBatch(Call[] calldata calls) external {
        for (uint256 i; i < calls.length; ++i) {
            (bool ok, bytes memory ret) = calls[i].target.call(calls[i].data);
            if (!ok) {
                assembly {
                    revert(add(ret, 32), mload(ret)) // bubble up the original error
                }
            }
        }
    }
}
