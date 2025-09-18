// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Raffle } from "../src/Raffle.sol";
import { Test, console2 } from "forge-std/Test.sol";
import { Vm } from "forge-std/Vm.sol";
import { DeployRaffle } from "../script/Raffle.s.sol";
import { VRFCoordinatorV2_5Mock } from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract RaffleTest is Test {
    
    Raffle raffle;
    address vrfCoordinator;

    address owner;
    address player1 = makeAddr("player1");
    address player2 = makeAddr("player2");
    address player3 = makeAddr("player3");
    address player4 = makeAddr("player4");

    /*//////////////////////////////////////////////////////////////
                                 SETUP
    //////////////////////////////////////////////////////////////*/    

    function setUp() public {
        (raffle, vrfCoordinator, owner) = new DeployRaffle().run();
    }

    function test__owner__address() public view {
        assertEq(
            raffle.owner(),
            owner
        );
    }

    function test__vrfCoorfintor() public view {
        assertEq(
            address(raffle.s_vrfCoordinator()),
            vrfCoordinator
        );
    }

    /*//////////////////////////////////////////////////////////////
                           ENTER RAFFLE TEST
    //////////////////////////////////////////////////////////////*/

    function test__entranceFee__must__enough(uint256 WEIAmount) public {
        vm.deal(address(this), WEIAmount);

        if (raffle.getEntranceFee() <= WEIAmount) {
            raffle.enterRaffle{value: address(this).balance}();
        } else {
            vm.expectRevert(Raffle.Raffle__IncorrectEntranceFee.selector);
            raffle.enterRaffle{value: address(this).balance}();
        }
    }    

    function test__cannot__enter__again() public {
        uint256 entranceFee = raffle.getEntranceFee();
        vm.deal(player1, entranceFee * 2);

        vm.startPrank(player1);

        raffle.enterRaffle{value: entranceFee}();
        vm.expectRevert(Raffle.Raffle__AlreadyEntered.selector);
        raffle.enterRaffle{value: entranceFee}();

        vm.stopPrank();
    }

    function test__can__enter() public {
        uint256 entranceFee = raffle.getEntranceFee();
        
        vm.deal(player1, entranceFee);
        vm.deal(player2, entranceFee);
        vm.deal(player3, entranceFee);
        vm.deal(player4, entranceFee);

        // record the logs
        vm.recordLogs();

        // enter raffles
        vm.prank(player1);
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(player2);
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(player3);
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(player4);
        raffle.enterRaffle{value: entranceFee}();

        // check settings
        assertEq(raffle.getCurrentGameId(), 0);
        assertEq(raffle.getCurrentExistingPlayers().length, 4);
        assertEq(raffle.getWinners().length, 0);
        assertEq(raffle.isEntered(0, player1), true);
        assertEq(raffle.isEntered(0, player2), true);
        assertEq(raffle.isEntered(0, player3), true);
        assertEq(raffle.isEntered(0, player4), true);
        assertEq(raffle.isRaffleStarted(), true);

        // check logs
        // entries - event emitted
        // topics - indexed arg in that entries
        Vm.Log[] memory entries = vm.getRecordedLogs();
        assertEq(address(uint160(uint256(entries[0].topics[1]))), player1);
        assertEq(address(uint160(uint256(entries[1].topics[1]))), player2);
        assertEq(address(uint160(uint256(entries[2].topics[1]))), player3);
        assertEq(address(uint160(uint256(entries[3].topics[1]))), player4);
    }

    function test__raffle__ended__cannot__enter() public {
        vm.deal(address(this), 100 ether);

        skip(raffle.getGameInterval() + 1 seconds);

        vm.expectRevert(Raffle.Raffle__Ended.selector);
        raffle.enterRaffle{value: 100 ether}();
    }

    /*//////////////////////////////////////////////////////////////
                              CHECK UPKEEP
    //////////////////////////////////////////////////////////////*/

    function test__checkUpKeep(uint256 currentTime) public {
        currentTime = bound(currentTime, block.timestamp, type(uint256).max);

        vm.warp(currentTime);
        
        (bool upKeepResult, ) = raffle.checkUpKeep();
        assertNotEq(upKeepResult, raffle.isRaffleStarted());
    }    

    /*//////////////////////////////////////////////////////////////
                             PERFORM UPKEEP
    //////////////////////////////////////////////////////////////*/

    function test__performUpKeep(uint256 currentTime) public {
        test__checkUpKeep(currentTime);

        if (raffle.isRaffleStarted()) {
            vm.expectRevert(Raffle.Raffle__NotNow.selector);
            raffle.performUpKeep("");
        } else {
            raffle.performUpKeep("");
        }
    }

    /*//////////////////////////////////////////////////////////////
                              WINNER TEST
    //////////////////////////////////////////////////////////////*/ 

    function test__oneMatch() public {
                
        uint256 entranceFee = raffle.getEntranceFee();
        
        vm.deal(player1, entranceFee);
        vm.deal(player2, entranceFee);
        vm.deal(player3, entranceFee);
        vm.deal(player4, entranceFee);
        console2.log("Player1: ", player1);
        console2.log("Player2: ", player2);
        console2.log("Player3: ", player3);
        console2.log("Player4: ", player4);

        // enter raffle
        vm.prank(player1);
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(player2);
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(player3);
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(player4);
        raffle.enterRaffle{value: entranceFee}();

        uint contractBal = address(raffle).balance;

        // after some time
        skip(raffle.getGameInterval() + 1 seconds);

        // perform upKeep
        vm.recordLogs();
        raffle.performUpKeep("");
        
        // now lets pretend we're chainlink node here
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];

        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(
            uint256(requestId),
            address(raffle)
        );

        // get winners
        address winner = raffle.getWinners()[raffle.getWinners().length - 1];

        // checks
        assertFalse(raffle.isRaffleStarted());
        assertEq(raffle.getCurrentExistingPlayers().length, 0);
        assertEq(raffle.getCurrentGameId(), 1);
        assertEq(raffle.getOwner().balance, contractBal / 2);
        assertEq(winner.balance, contractBal / 2);
    }    

    function test__contractWinner__shouldnt__receive__funds() public {
        uint256 entranceFee = raffle.getEntranceFee();

        Cont1 cont1 = new Cont1();
        Cont2 cont2 = new Cont2();
        Cont3 cont3 = new Cont3();
        Cont4 cont4 = new Cont4();
        
        vm.deal(address(cont1), entranceFee);
        vm.deal(address(cont2), entranceFee);
        vm.deal(address(cont3), entranceFee);
        vm.deal(address(cont4), entranceFee);

        // enter raffle
        vm.prank(address(cont1));
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(address(cont2));
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(address(cont3));
        raffle.enterRaffle{value: entranceFee}();
        vm.prank(address(cont4));
        raffle.enterRaffle{value: entranceFee}();

        uint256 contBal = address(raffle).balance;

        // after some time
        skip(raffle.getGameInterval() + 1 seconds);

        // perform upKeep
        vm.recordLogs();
        raffle.performUpKeep("");
        
        // now lets pretend we're chainlink node here
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];

        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(
            uint256(requestId),
            address(raffle)
        );

        // get winners and checks
        address winner = raffle.getWinners()[raffle.getWinners().length - 1];
        assertEq(winner.balance, 0);
        assertEq(raffle.getOwner().balance, contBal);
    }

    function test__onlyOneWinner() public {
        uint256 entranceFee = raffle.getEntranceFee();

        hoax(player1, entranceFee);
        raffle.enterRaffle{value: entranceFee}();

        // after some time
        skip(raffle.getGameInterval() + 1 seconds);
        uint256 contBal = address(raffle).balance;

        // perform upKeep        
        // one winner has no randomness
        raffle.performUpKeep("");

        assertEq(player1, raffle.getWinners()[raffle.getWinners().length - 1]);
        assertEq(raffle.getOwner().balance, contBal / 2);
        assertEq(player1.balance, contBal / 2);
        assertFalse(raffle.isRaffleStarted());
        assertEq(raffle.getCurrentExistingPlayers().length, 0);
        assertEq(raffle.getCurrentGameId(), 1);        
    }

    function test__no__winner() public {
        assertTrue(raffle.isRaffleStarted());
        skip(raffle.getGameInterval() + 1 seconds);
        assertFalse(raffle.isRaffleStarted());

        // since no winner
        // no randomness as well
        raffle.performUpKeep("");

        assertEq(raffle.getWinners().length, 1);
        assertEq(raffle.getWinners()[0], address(0));
    }

    /*//////////////////////////////////////////////////////////////
                                 ON OFF
    //////////////////////////////////////////////////////////////*/

    function test__on__off() public {
        // start
        assertTrue(raffle.isRaffleStarted());

        skip(raffle.getGameInterval() + 1 seconds);
        raffle.performUpKeep("");

        // ends
        assertFalse(raffle.isRaffleStarted());

        skip(raffle.getGameInterval() + 1 seconds);
        raffle.performUpKeep("");

        // start
        assertTrue(raffle.isRaffleStarted());

        skip(raffle.getGameInterval() + 1 seconds);
        raffle.performUpKeep("");

        // ends
        assertFalse(raffle.isRaffleStarted());

        skip(raffle.getGameInterval() + 1 seconds);
        raffle.performUpKeep("");

        // start
        assertTrue(raffle.isRaffleStarted());

        skip(raffle.getGameInterval() + 1 seconds);
        raffle.performUpKeep("");

        // ends
        assertFalse(raffle.isRaffleStarted());
    }    

    

}

contract Cont1 {}
contract Cont2 {}
contract Cont3 {}
contract Cont4 {}