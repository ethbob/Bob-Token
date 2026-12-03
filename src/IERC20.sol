// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ERC-20 interface
/// @notice The standard interface from EIP-20: https://eips.ethereum.org/EIPS/eip-20
interface IERC20 {
    /// @notice Emitted when `value` tokens move from `from` to `to`.
    /// Minting is a transfer from address(0), burning is a transfer to address(0).
    event Transfer(address indexed from, address indexed to, uint256 value);

    /// @notice Emitted when `owner` sets `spender`'s allowance to `value`.
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}

/// @title Optional metadata part of ERC-20
interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}
