// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Script } from "forge-std/Script.sol";
import { Test } from "forge-std/Test.sol";
import { Raffle } from "../src/Raffle.sol";
import { VRFCoordinatorV2_5Mock } from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import { LinkToken } from "@chainlink/contracts/src/v0.8/shared/token/ERC677/LinkToken.sol";

contract DeployRaffle is Script, Test {

    address Owner = makeAddr("Owner");
    modifier broadcast() {
        vm.startBroadcast(Owner);
        _;
        vm.stopBroadcast();
    }

    /*//////////////////////////////////////////////////////////////
                                  RUN
    //////////////////////////////////////////////////////////////*/    

    function run() public returns(Raffle, address, address) {
        return _vrfConfig();
    }

    /*//////////////////////////////////////////////////////////////
                               VRF CONFIG
    //////////////////////////////////////////////////////////////*/    

    function _vrfConfig() private broadcast returns(Raffle, address, address) {
        // 1. deploy vrfCoordinator
        address _vrfCoordinator = address(
            new VRFCoordinatorV2_5Mock({
                _baseFee: 0.25 ether,         // min fees in link to make VRF request, here 0.25 ether == 0.25 link
                _gasPrice: 1e9,               // total cost per 1 unit gas
                _weiPerUnitLink: 0.004 ether  // conversion rate between ETH & LINK, here 0.004 ETH per LINK
            })
        );       

        // 2. create subscription
        uint256 subscriptionId = VRFCoordinatorV2_5Mock(_vrfCoordinator).createSubscription();

        // 3. fund subscription
        VRFCoordinatorV2_5Mock(_vrfCoordinator).fundSubscription({
            _subId: subscriptionId, 
            _amount: 100 ether
        });

        // 4. deploy Raffle contract
        Raffle raffle = new Raffle({
            entranceFee: 0.01 ether, 
            vrfCoordinatorContract: _vrfCoordinator,
            keyHash: keccak256(abi.encodePacked(bytes("whatever key hash is find, regardless"))),
            subscriptionId: subscriptionId,
            callbackGasLimit: 500_000           
        });    
        _test(
            keccak256(abi.encodePacked(bytes("whatever key hash is find, regardless"))), 
            subscriptionId, 
            raffle
        );  

        // 5. add consumer 
        VRFCoordinatorV2_5Mock(_vrfCoordinator).addConsumer({
            subId: subscriptionId, 
            consumer: address(raffle)
        });

        return (raffle, _vrfCoordinator, Owner);
    }

    function _test(bytes32 _keyHash, uint256 _subscriptionId, Raffle raffle) private view {
        assertEq(raffle.getKeyHash(), _keyHash);
        assertEq(raffle.getSubscriptionId(), _subscriptionId);
        assertEq(raffle.getCallbackGasLimit(), 500_000);
        assertEq(raffle.getRequestConfirmations(), 3);
        assertEq(raffle.getNumWords(), 1);
        assertEq(raffle.getEntranceFee(), 0.01 ether);
        assertEq(raffle.getGameInterval(), 2 weeks);
    }

}