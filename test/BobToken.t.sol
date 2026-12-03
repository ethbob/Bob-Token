// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {BobToken} from "../src/BobToken.sol";
import {ERC20} from "../src/ERC20.sol";

contract BobTokenTest is Test {
    BobToken internal token;

    address internal owner = makeAddr("owner");
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    uint256 internal constant INITIAL_SUPPLY = 100_000 ether;

    // Events are redeclared so vm.expectEmit can compare them.
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    function setUp() public {
        token = new BobToken(owner, INITIAL_SUPPLY);
    }

    // ------------------------------------------------------------------
    // Deployment and metadata
    // ------------------------------------------------------------------
    function test_Metadata() public view {
        assertEq(token.name(), "Bob Token");
        assertEq(token.symbol(), "BOB");
        assertEq(token.decimals(), 18);
    }

    function test_InitialSupplyGoesToOwner() public view {
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
        assertEq(token.owner(), owner);
    }

    function test_DeployerCanBeDifferentFromOwner() public {
        // Deployed by this test contract, owned by alice.
        BobToken t = new BobToken(alice, 1 ether);
        assertEq(t.owner(), alice);
        assertEq(t.balanceOf(alice), 1 ether);
    }

    function test_RevertWhen_DeployWithZeroOwner() public {
        vm.expectRevert(abi.encodeWithSelector(BobToken.InvalidOwner.selector, address(0)));
        new BobToken(address(0), 1 ether);
    }

    function test_RevertWhen_InitialSupplyAboveCap() public {
        uint256 tooMuch = token.MAX_SUPPLY() + 1;
        vm.expectRevert(abi.encodeWithSelector(BobToken.CapExceeded.selector, tooMuch, token.MAX_SUPPLY()));
        new BobToken(owner, tooMuch);
    }

    // ------------------------------------------------------------------
    // transfer
    // ------------------------------------------------------------------
    function test_Transfer() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(owner, alice, 100 ether);

        vm.prank(owner);
        bool ok = token.transfer(alice, 100 ether);

        assertTrue(ok);
        assertEq(token.balanceOf(alice), 100 ether);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - 100 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY); // transfers never change supply
    }

    function test_TransferToSelfKeepsBalance() public {
        vm.prank(owner);
        token.transfer(owner, 10 ether);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
    }

    function test_TransferZeroAmount() public {
        vm.prank(alice); // alice has 0 tokens, a 0 transfer is still valid per EIP-20
        assertTrue(token.transfer(bob, 0));
    }

    function test_RevertWhen_TransferMoreThanBalance() public {
        vm.expectRevert(
            abi.encodeWithSelector(ERC20.ERC20InsufficientBalance.selector, alice, 0, 1)
        );
        vm.prank(alice);
        token.transfer(bob, 1);
    }

    function test_RevertWhen_TransferToZeroAddress() public {
        vm.expectRevert(abi.encodeWithSelector(ERC20.ERC20InvalidReceiver.selector, address(0)));
        vm.prank(owner);
        token.transfer(address(0), 1 ether);
    }

    // ------------------------------------------------------------------
    // approve / allowance / transferFrom
    // ------------------------------------------------------------------
    function test_Approve() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Approval(owner, alice, 50 ether);

        vm.prank(owner);
        assertTrue(token.approve(alice, 50 ether));
        assertEq(token.allowance(owner, alice), 50 ether);
    }

    function test_ApproveOverwritesInsteadOfAdding() public {
        vm.startPrank(owner);
        token.approve(alice, 50 ether);
        token.approve(alice, 20 ether);
        vm.stopPrank();
        assertEq(token.allowance(owner, alice), 20 ether);
    }

    function test_RevertWhen_ApproveZeroSpender() public {
        vm.expectRevert(abi.encodeWithSelector(ERC20.ERC20InvalidSpender.selector, address(0)));
        vm.prank(owner);
        token.approve(address(0), 1 ether);
    }

    function test_TransferFrom() public {
        vm.prank(owner);
        token.approve(alice, 50 ether);

        vm.prank(alice);
        assertTrue(token.transferFrom(owner, bob, 30 ether));

        assertEq(token.balanceOf(bob), 30 ether);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - 30 ether);
        assertEq(token.allowance(owner, alice), 20 ether); // allowance decreased
    }

    function test_InfiniteAllowanceIsNotDecreased() public {
        vm.prank(owner);
        token.approve(alice, type(uint256).max);

        vm.prank(alice);
        token.transferFrom(owner, bob, 30 ether);

        assertEq(token.allowance(owner, alice), type(uint256).max);
    }

    function test_RevertWhen_TransferFromWithoutAllowance() public {
        vm.expectRevert(
            abi.encodeWithSelector(ERC20.ERC20InsufficientAllowance.selector, alice, 0, 1 ether)
        );
        vm.prank(alice);
        token.transferFrom(owner, bob, 1 ether);
    }

    function test_RevertWhen_TransferFromMoreThanAllowance() public {
        vm.prank(owner);
        token.approve(alice, 10 ether);

        vm.expectRevert(
            abi.encodeWithSelector(ERC20.ERC20InsufficientAllowance.selector, alice, 10 ether, 11 ether)
        );
        vm.prank(alice);
        token.transferFrom(owner, bob, 11 ether);
    }

    function test_RevertWhen_TransferFromMoreThanBalance() public {
        // alice has an allowance from bob, but bob has no tokens.
        vm.prank(bob);
        token.approve(alice, 5 ether);

        vm.expectRevert(
            abi.encodeWithSelector(ERC20.ERC20InsufficientBalance.selector, bob, 0, 5 ether)
        );
        vm.prank(alice);
        token.transferFrom(bob, alice, 5 ether);
    }

    // ------------------------------------------------------------------
    // mint / cap
    // ------------------------------------------------------------------
    function test_OwnerCanMint() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(address(0), alice, 1_000 ether);

        vm.prank(owner);
        token.mint(alice, 1_000 ether);

        assertEq(token.balanceOf(alice), 1_000 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY + 1_000 ether);
    }

    function test_RevertWhen_NonOwnerMints() public {
        vm.expectRevert(abi.encodeWithSelector(BobToken.NotOwner.selector, alice));
        vm.prank(alice);
        token.mint(alice, 1 ether);
    }

    function test_MintUpToCapExactly() public {
        uint256 available = token.MAX_SUPPLY() - token.totalSupply();
        vm.prank(owner);
        token.mint(bob, available);
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
    }

    function test_RevertWhen_MintAboveCap() public {
        uint256 available = token.MAX_SUPPLY() - token.totalSupply();
        vm.expectRevert(abi.encodeWithSelector(BobToken.CapExceeded.selector, available + 1, available));
        vm.prank(owner);
        token.mint(bob, available + 1);
    }

    function test_RevertWhen_MintToZeroAddress() public {
        vm.expectRevert(abi.encodeWithSelector(ERC20.ERC20InvalidReceiver.selector, address(0)));
        vm.prank(owner);
        token.mint(address(0), 1 ether);
    }

    // ------------------------------------------------------------------
    // burn
    // ------------------------------------------------------------------
    function test_Burn() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(owner, address(0), 10 ether);

        vm.prank(owner);
        token.burn(10 ether);

        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - 10 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY - 10 ether);
    }

    function test_BurnFreesRoomUnderCap() public {
        vm.startPrank(owner);
        token.mint(owner, token.MAX_SUPPLY() - token.totalSupply()); // fill to cap
        token.burn(5 ether);
        token.mint(alice, 5 ether); // room again
        vm.stopPrank();
        assertEq(token.totalSupply(), token.MAX_SUPPLY());
    }

    function test_RevertWhen_BurnMoreThanBalance() public {
        vm.expectRevert(
            abi.encodeWithSelector(ERC20.ERC20InsufficientBalance.selector, alice, 0, 1 ether)
        );
        vm.prank(alice);
        token.burn(1 ether);
    }

    function test_BurnFromUsesAllowance() public {
        vm.prank(owner);
        token.approve(alice, 10 ether);

        vm.prank(alice);
        token.burnFrom(owner, 4 ether);

        assertEq(token.allowance(owner, alice), 6 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY - 4 ether);
    }

    function test_RevertWhen_BurnFromWithoutAllowance() public {
        vm.expectRevert(
            abi.encodeWithSelector(ERC20.ERC20InsufficientAllowance.selector, alice, 0, 1 ether)
        );
        vm.prank(alice);
        token.burnFrom(owner, 1 ether);
    }

    // ------------------------------------------------------------------
    // ownership
    // ------------------------------------------------------------------
    function test_TransferOwnership() public {
        vm.expectEmit(true, true, false, false, address(token));
        emit OwnershipTransferred(owner, alice);

        vm.prank(owner);
        token.transferOwnership(alice);
        assertEq(token.owner(), alice);

        // Old owner lost minting rights, new owner has them.
        vm.expectRevert(abi.encodeWithSelector(BobToken.NotOwner.selector, owner));
        vm.prank(owner);
        token.mint(owner, 1);

        vm.prank(alice);
        token.mint(alice, 1);
    }

    function test_RevertWhen_NonOwnerTransfersOwnership() public {
        vm.expectRevert(abi.encodeWithSelector(BobToken.NotOwner.selector, alice));
        vm.prank(alice);
        token.transferOwnership(alice);
    }

    function test_RevertWhen_TransferOwnershipToZero() public {
        vm.expectRevert(abi.encodeWithSelector(BobToken.InvalidOwner.selector, address(0)));
        vm.prank(owner);
        token.transferOwnership(address(0));
    }

    // ------------------------------------------------------------------
    // Fuzz tests: Foundry runs each with hundreds of random inputs
    // ------------------------------------------------------------------
    function testFuzz_Transfer(address to, uint256 amount) public {
        vm.assume(to != address(0) && to != owner);
        amount = bound(amount, 0, INITIAL_SUPPLY);

        vm.prank(owner);
        token.transfer(to, amount);

        assertEq(token.balanceOf(to), amount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
    }

    function testFuzz_TransferFrom(uint256 approved, uint256 spent) public {
        approved = bound(approved, 0, INITIAL_SUPPLY);
        spent = bound(spent, 0, approved);

        vm.prank(owner);
        token.approve(alice, approved);

        vm.prank(alice);
        token.transferFrom(owner, bob, spent);

        assertEq(token.balanceOf(bob), spent);
        assertEq(token.allowance(owner, alice), approved - spent);
    }

    function testFuzz_MintNeverExceedsCap(uint256 amount) public {
        uint256 available = token.MAX_SUPPLY() - token.totalSupply();
        vm.prank(owner);
        if (amount > available) {
            vm.expectRevert(abi.encodeWithSelector(BobToken.CapExceeded.selector, amount, available));
            token.mint(alice, amount);
        } else {
            token.mint(alice, amount);
        }
        assertLe(token.totalSupply(), token.MAX_SUPPLY());
    }
}
