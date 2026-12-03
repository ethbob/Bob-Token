// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20, IERC20Metadata} from "./IERC20.sol";

/// @title ERC20
/// @notice A from-scratch implementation of the ERC-20 standard (no OpenZeppelin import).
/// @dev Error names follow EIP-6093 (standard custom errors for tokens), so wallets and
///      explorers can decode them the same way as errors from other ERC-20 contracts.
abstract contract ERC20 is IERC20Metadata {
    // ---------------------------------------------------------------------
    // Errors (EIP-6093)
    // ---------------------------------------------------------------------
    error ERC20InsufficientBalance(address sender, uint256 balance, uint256 needed);
    error ERC20InvalidSender(address sender);
    error ERC20InvalidReceiver(address receiver);
    error ERC20InsufficientAllowance(address spender, uint256 allowance, uint256 needed);
    error ERC20InvalidApprover(address approver);
    error ERC20InvalidSpender(address spender);

    // ---------------------------------------------------------------------
    // Storage
    // ---------------------------------------------------------------------
    mapping(address account => uint256) private _balances;
    mapping(address owner => mapping(address spender => uint256)) private _allowances;
    uint256 private _totalSupply;

    string private _name;
    string private _symbol;

    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
    }

    // ---------------------------------------------------------------------
    // Metadata
    // ---------------------------------------------------------------------
    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    /// @notice 18 decimals, like ETH: 1 token = 10**18 smallest units.
    function decimals() public view virtual returns (uint8) {
        return 18;
    }

    // ---------------------------------------------------------------------
    // Views
    // ---------------------------------------------------------------------
    function totalSupply() public view virtual returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view virtual returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view virtual returns (uint256) {
        return _allowances[owner][spender];
    }

    // ---------------------------------------------------------------------
    // Actions
    // ---------------------------------------------------------------------
    function transfer(address to, uint256 value) public virtual returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    /// @notice Sets the allowance to exactly `value` (it does not add to the old one).
    /// @dev Known ERC-20 caveat: changing a non-zero allowance to another non-zero value can be
    ///      front-run by the spender. Safer pattern for users: set to 0 first, then to the new value.
    function approve(address spender, uint256 value) public virtual returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public virtual returns (bool) {
        _spendAllowance(from, msg.sender, value);
        _transfer(from, to, value);
        return true;
    }

    // ---------------------------------------------------------------------
    // Internal logic
    // ---------------------------------------------------------------------
    function _transfer(address from, address to, uint256 value) internal {
        if (from == address(0)) revert ERC20InvalidSender(address(0));
        if (to == address(0)) revert ERC20InvalidReceiver(address(0));
        _update(from, to, value);
    }

    function _mint(address account, uint256 value) internal {
        if (account == address(0)) revert ERC20InvalidReceiver(address(0));
        _update(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal {
        if (account == address(0)) revert ERC20InvalidSender(address(0));
        _update(account, address(0), value);
    }

    /// @dev Single place where balances and supply change. Transfer, mint and burn all go
    ///      through here, so the invariant "sum of balances == totalSupply" is kept in one function.
    function _update(address from, address to, uint256 value) internal virtual {
        if (from == address(0)) {
            // Mint: checked addition, reverts if totalSupply would overflow.
            _totalSupply += value;
        } else {
            uint256 fromBalance = _balances[from];
            if (fromBalance < value) revert ERC20InsufficientBalance(from, fromBalance, value);
            unchecked {
                // Safe: checked above that value <= fromBalance.
                _balances[from] = fromBalance - value;
            }
        }

        if (to == address(0)) {
            unchecked {
                // Safe: value <= fromBalance <= totalSupply.
                _totalSupply -= value;
            }
        } else {
            unchecked {
                // Safe: a balance can never exceed totalSupply, which is checked on mint.
                _balances[to] += value;
            }
        }

        emit Transfer(from, to, value);
    }

    function _approve(address owner, address spender, uint256 value) internal {
        if (owner == address(0)) revert ERC20InvalidApprover(address(0));
        if (spender == address(0)) revert ERC20InvalidSpender(address(0));
        _allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    /// @dev An allowance of type(uint256).max means "unlimited" and is never decreased.
    ///      This saves gas for DEX routers and other contracts users trust permanently.
    function _spendAllowance(address owner, address spender, uint256 value) internal {
        uint256 current = _allowances[owner][spender];
        if (current != type(uint256).max) {
            if (current < value) revert ERC20InsufficientAllowance(spender, current, value);
            unchecked {
                _allowances[owner][spender] = current - value;
            }
        }
    }
}
