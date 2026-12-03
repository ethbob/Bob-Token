// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {BobToken} from "../src/BobToken.sol";

/// @notice The handler is the only contract the fuzzer calls. It turns random inputs into
///         valid actions (transfer, approve, transferFrom, mint, burn) between a few known users,
///         and remembers who ever held tokens so the invariant can sum their balances.
contract Handler is Test {
    BobToken internal token;
    address internal owner;
    address[] public actors;

    constructor(BobToken token_, address owner_) {
        token = token_;
        owner = owner_;
        actors.push(owner_);
        actors.push(makeAddr("alice"));
        actors.push(makeAddr("bob"));
        actors.push(makeAddr("carol"));
    }

    function actorsCount() external view returns (uint256) {
        return actors.length;
    }

    function _actor(uint256 seed) internal view returns (address) {
        return actors[seed % actors.length];
    }

    function transfer(uint256 fromSeed, uint256 toSeed, uint256 amount) external {
        address from = _actor(fromSeed);
        amount = bound(amount, 0, token.balanceOf(from));
        vm.prank(from);
        token.transfer(_actor(toSeed), amount);
    }

    function approve(uint256 ownerSeed, uint256 spenderSeed, uint256 amount) external {
        vm.prank(_actor(ownerSeed));
        token.approve(_actor(spenderSeed), amount);
    }

    function transferFrom(uint256 fromSeed, uint256 spenderSeed, uint256 toSeed, uint256 amount) external {
        address from = _actor(fromSeed);
        address spender = _actor(spenderSeed);
        uint256 maxAmount = token.balanceOf(from);
        uint256 allowed = token.allowance(from, spender);
        if (allowed < maxAmount) maxAmount = allowed;
        amount = bound(amount, 0, maxAmount);
        vm.prank(spender);
        token.transferFrom(from, _actor(toSeed), amount);
    }

    function mint(uint256 toSeed, uint256 amount) external {
        amount = bound(amount, 0, token.MAX_SUPPLY() - token.totalSupply());
        vm.prank(owner);
        token.mint(_actor(toSeed), amount);
    }

    function burn(uint256 fromSeed, uint256 amount) external {
        address from = _actor(fromSeed);
        amount = bound(amount, 0, token.balanceOf(from));
        vm.prank(from);
        token.burn(amount);
    }
}

contract BobTokenInvariantTest is Test {
    BobToken internal token;
    Handler internal handler;

    function setUp() public {
        address owner = makeAddr("owner");
        token = new BobToken(owner, 100_000 ether);
        handler = new Handler(token, owner);
        targetContract(address(handler));
    }

    /// @notice Tokens are never created or lost by accident:
    ///         the sum of all balances always equals totalSupply.
    function invariant_SumOfBalancesEqualsTotalSupply() public view {
        uint256 sum;
        for (uint256 i; i < handler.actorsCount(); ++i) {
            sum += token.balanceOf(handler.actors(i));
        }
        assertEq(sum, token.totalSupply());
    }

    /// @notice The cap holds after any sequence of actions.
    function invariant_SupplyNeverAboveCap() public view {
        assertLe(token.totalSupply(), token.MAX_SUPPLY());
    }
}
