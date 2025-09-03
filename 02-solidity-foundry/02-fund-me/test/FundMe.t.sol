// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Test } from "forge-std/Test.sol";
import { DeployFundMe } from "../script/FundMe.s.sol";
import { FundMe } from "../src/FundMe.sol";

contract FundMeTest is Test {
    
    address Owner = makeAddr("Owner");
    address User1 = makeAddr("User1");
    address User2 = makeAddr("User2");
    address User3 = makeAddr("User3");

    FundMe fundMe;
    address aggregator;

    modifier getRich() {
        vm.deal(Owner, 100 ether);
        vm.deal(User1, 100 ether);
        vm.deal(User2, 100 ether);
        vm.deal(User3, 100 ether);
        vm.deal(address(this), 100 ether);
        _;
    }

    /*//////////////////////////////////////////////////////////////
                                 setUp
    //////////////////////////////////////////////////////////////*/    

    function setUp() public {
        DeployFundMe deployFundMe = new DeployFundMe();
        (fundMe, aggregator) = deployFundMe.run();
    }

    /*//////////////////////////////////////////////////////////////
                             CONSTANT TEST
    //////////////////////////////////////////////////////////////*/    

    function test_Minimum_Funding_is_Five_USD() public view {
        assertEq(fundMe.i_minimumUSD(), 5 ether);
    }
    function test_Owner_address() public view {
        assertEq(fundMe.i_owner(), Owner);
    }
    function test_priceFeed_version() public view {
        if (block.chainid == 11155111) {
            assertEq(fundMe.getVersion(), 4);
        } else {
            assertEq(fundMe.getVersion(), 0);
        }
    }
    function test_priceFeed_address() public view {
        assertEq(fundMe.i_aggregator(), aggregator);
    }

    /*//////////////////////////////////////////////////////////////
                              FAILURE TEST
    //////////////////////////////////////////////////////////////*/

    function test_funding_below_minimum_will_fail() public getRich {
        vm.expectRevert(FundMe.NotEnoughETHSent.selector);
        fundMe.fund{value: 0.0001 ether}();
    }    
    function test_funderWithdraw_will_fail_with_zero_withdrawal() public getRich {
        vm.expectRevert(FundMe.zeroAmount.selector);
        fundMe.funderWithdraw(0);
    }
    function test_ownerWithdraw_will_fail_with_nonOwner_caller() public getRich {
        vm.expectRevert(FundMe.notOwner.selector);
        fundMe.ownerWithdraw();
    }

    /*//////////////////////////////////////////////////////////////
                              SUCESS TEST
    //////////////////////////////////////////////////////////////*/

    function test_can_fund() public getRich {
        // User1 deposits 5 ether
        vm.prank(User1);
        fundMe.fund{value: 5 ether}();

        // checks the funding amount
        (uint User1Index, uint User1FundedAmount, uint totalFunders) = fundMe.getFundedAmount(User1);
        assertEq(User1Index, 0);
        assertEq(User1FundedAmount, 5 ether);
        assertEq(totalFunders, 1);

        // User2 deposits 15 ether
        vm.prank(User2);
        fundMe.fund{value: 15 ether}();

        // checks the funding amount
        (uint User2Index, uint User2FundedAmount, uint TotalFunders) = fundMe.getFundedAmount(User2);
        assertEq(User2Index, 1);
        assertEq(User2FundedAmount, 15 ether);
        assertEq(TotalFunders, 2);

        // funded 5 ether + 15 ether = 20 ether
        assertEq(address(fundMe).balance, 20 ether);
    }    

    function test_funder_can_withdraw() public getRich {
        // User1 User2 User3 address(this) deposits
        vm.prank(User1);
        fundMe.fund{value: 5 ether}();

        vm.prank(User2);
        fundMe.fund{value: 15 ether}();

        vm.prank(User3);
        fundMe.fund{value: 25 ether}();

        vm.prank(address(this));
        fundMe.fund{value: 35 ether}();

        (uint User2Index, uint User2FundedAmount, uint TotalFunders) = fundMe.getFundedAmount(User2);
        
        assertEq(User2Index, 1);
        assertEq(User2FundedAmount, 15 ether);
        assertEq(TotalFunders, 4);        

        // User2 withdraw all
        vm.prank(User2);
        fundMe.funderWithdraw(type(uint).max);

        // checks the funding amount
        (User2Index, User2FundedAmount, TotalFunders) = fundMe.getFundedAmount(User2);
        
        assertEq(User2Index, type(uint).max);
        assertEq(User2FundedAmount, 0);
        assertEq(TotalFunders, 3);
    }

    function test_owner_can_withdraw() public getRich {
        // User1 User2 User3 address(this) deposits
        vm.prank(User1);
        fundMe.fund{value: 5 ether}();

        vm.prank(User2);
        fundMe.fund{value: 15 ether}();

        vm.prank(User3);
        fundMe.fund{value: 25 ether}();

        vm.prank(address(this));
        fundMe.fund{value: 35 ether}();

        (uint User1Index, uint User1FundedAmount, ) = fundMe.getFundedAmount(User1);
        assertEq(User1Index, 0);
        assertEq(User1FundedAmount, 5 ether);

        (uint User2Index, uint User2FundedAmount, ) = fundMe.getFundedAmount(User2);
        assertEq(User2Index, 1);
        assertEq(User2FundedAmount, 15 ether);

        (uint User3Index, uint User3FundedAmount, ) = fundMe.getFundedAmount(User3);
        assertEq(User3Index, 2);
        assertEq(User3FundedAmount, 25 ether);

        (uint thisIndex, uint thisFundedAmount, ) = fundMe.getFundedAmount(address(this));
        assertEq(thisIndex, 3);
        assertEq(thisFundedAmount, 35 ether);

        assertEq(
            address(fundMe).balance,
            User1FundedAmount + User2FundedAmount + User3FundedAmount + thisFundedAmount
        );

        // owner withdraw all
        vm.prank(Owner);
        fundMe.ownerWithdraw();

        assertEq(address(fundMe).balance, 0);
        
        (User1Index, User1FundedAmount, ) = fundMe.getFundedAmount(User1);
        assertEq(User1Index, type(uint).max);
        assertEq(User1FundedAmount, 0);

        (User2Index, User2FundedAmount, ) = fundMe.getFundedAmount(User2);
        assertEq(User2Index, type(uint).max);
        assertEq(User2FundedAmount, 0);

        (User3Index, User3FundedAmount, ) = fundMe.getFundedAmount(User3);
        assertEq(User3Index, type(uint).max);
        assertEq(User3FundedAmount, 0);

        (thisIndex, thisFundedAmount, ) = fundMe.getFundedAmount(address(this));
        assertEq(thisIndex, type(uint).max);
        assertEq(thisFundedAmount, 0);
    }

}