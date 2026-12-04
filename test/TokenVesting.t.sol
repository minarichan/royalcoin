// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Royalcoin} from "../src/Royalcoin.sol";
import {TokenVesting} from "../src/TokenVesting.sol";

contract TokenVestingTest is Test {
    Royalcoin token;
    TokenVesting vesting;

    address alice = makeAddr("alice");
    address mallory = makeAddr("mallory");

    uint256 constant TOTAL = 3600 ether;
    uint64 constant CLIFF = 90 days;
    uint64 constant DURATION = 360 days;
    uint64 start;

    function setUp() public {
        token = new Royalcoin();
        start = uint64(block.timestamp);
        vesting = new TokenVesting(token, alice, start, CLIFF, DURATION);
        token.transfer(address(vesting), TOTAL);
    }

    function test_NothingBeforeCliff() public {
        vm.warp(start + CLIFF - 1);
        assertEq(vesting.releasable(), 0);
        vm.prank(alice);
        vm.expectRevert(TokenVesting.NothingToRelease.selector);
        vesting.release();
    }

    function test_CliffUnlocksAccruedAmount() public {
        vm.warp(start + CLIFF);
        assertEq(vesting.releasable(), 900 ether);
    }

    function test_ReleaseHalfway() public {
        vm.warp(start + 180 days);
        vm.prank(alice);
        vesting.release();

        assertEq(token.balanceOf(alice), 1800 ether);
        assertEq(vesting.released(), 1800 ether);
    }

    function test_EverythingAfterEnd() public {
        vm.warp(start + DURATION + 1 days);
        vm.prank(alice);
        vesting.release();

        assertEq(token.balanceOf(alice), TOTAL);
        assertEq(token.balanceOf(address(vesting)), 0);
    }

    function test_MultipleReleasesAddUp() public {
        vm.warp(start + 120 days);
        vm.prank(alice);
        vesting.release();
        vm.warp(start + DURATION);
        vm.prank(alice);
        vesting.release();

        assertEq(token.balanceOf(alice), TOTAL);
    }

    function test_RevertIf_NotBeneficiary() public {
        vm.warp(start + DURATION);
        vm.prank(mallory);
        vm.expectRevert(TokenVesting.NotBeneficiary.selector);
        vesting.release();
    }

    function test_RevertIf_CliffLongerThanDuration() public {
        vm.expectRevert(TokenVesting.InvalidSchedule.selector);
        new TokenVesting(token, alice, start, DURATION + 1, DURATION);
    }

    function test_RevertIf_ZeroBeneficiary() public {
        vm.expectRevert(TokenVesting.InvalidSchedule.selector);
        new TokenVesting(token, address(0), start, CLIFF, DURATION);
    }

    function test_VestedAmountSchedule() public view {
        assertEq(vesting.vestedAmount(start), 0);
        assertEq(vesting.vestedAmount(start + CLIFF - 1), 0);
        assertEq(vesting.vestedAmount(start + 180 days), 1800 ether);
        assertEq(vesting.vestedAmount(start + DURATION), TOTAL);
    }
}
