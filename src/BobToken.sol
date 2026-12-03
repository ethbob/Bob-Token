// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "./ERC20.sol";

/// @title BobToken (BOB)
/// @notice ERC-20 token with a hard supply cap, owner-only minting and holder burning.
contract BobToken is ERC20 {
    /// @notice Supply can never go above this number (1,000,000 BOB).
    uint256 public constant MAX_SUPPLY = 1_000_000 ether;

    address public owner;

    error NotOwner(address caller);
    error InvalidOwner(address newOwner);
    error CapExceeded(uint256 requested, uint256 available);

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    /// @param initialOwner Address that controls minting.
    /// @param initialSupply Tokens minted to `initialOwner` at deployment (in smallest units).
    constructor(address initialOwner, uint256 initialSupply) ERC20("Bob Token", "BOB") {
        if (initialOwner == address(0)) revert InvalidOwner(address(0));
        owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
        // Internal call: the deployer may differ from initialOwner, so onlyOwner must not apply here.
        _mintCapped(initialOwner, initialSupply);
    }

    /// @notice Creates new tokens. Only the owner can call it, and never above MAX_SUPPLY.
    function mint(address to, uint256 amount) external onlyOwner {
        _mintCapped(to, amount);
    }

    function _mintCapped(address to, uint256 amount) private {
        uint256 available = MAX_SUPPLY - totalSupply();
        if (amount > available) revert CapExceeded(amount, available);
        _mint(to, amount);
    }

    /// @notice Destroys `amount` of the caller's own tokens.
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }

    /// @notice Destroys tokens of `account`, using the caller's allowance (like transferFrom).
    function burnFrom(address account, uint256 amount) external {
        _spendAllowance(account, msg.sender, amount);
        _burn(account, amount);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert InvalidOwner(address(0));
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
}
