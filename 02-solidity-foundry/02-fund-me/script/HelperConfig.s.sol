// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Script } from "forge-std/Script.sol";
import { MockV3Aggregator } from "@chainlink/contracts/src/v0.8/tests/MockV3Aggregator.sol";

contract MagicNumber {
    uint SEPOLIA_CHAIN_ID = 11155111;
    uint ANVIL_CHAIN_ID = 31337;

    address SEPOLIA_ETH_USD_PRICE_FEED = 0x694AA1769357215DE4FAC081bf1f309aDC325306;
    uint256 MINIMUM_USD_TO_FUND = 5 ether;
}

contract HelperConfig is Script, MagicNumber {

    /*//////////////////////////////////////////////////////////////
                                 STRUCT
    //////////////////////////////////////////////////////////////*/    

    struct Config {
        address priceFeed;
        uint256 minimumUSDToFund;
    }
    Config config;

    function getConfig() public view returns(Config memory) {
        return config;
    }

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/    

    constructor() {
        if (block.chainid == SEPOLIA_CHAIN_ID) {
            config = _getSepoliaETHConfig();
        } else if (block.chainid == ANVIL_CHAIN_ID) {
            config = _getAnvilConfig();
        } else {
            revert("Unsupported network");
        }
    }

    /*//////////////////////////////////////////////////////////////
                                SEPOLIA
    //////////////////////////////////////////////////////////////*/    

    function _getSepoliaETHConfig() private view returns(Config memory) {
        return Config({
            priceFeed: SEPOLIA_ETH_USD_PRICE_FEED,
            minimumUSDToFund: MINIMUM_USD_TO_FUND   
        });
    }

    /*//////////////////////////////////////////////////////////////
                                 ANVIL
    //////////////////////////////////////////////////////////////*/

    function _getAnvilConfig() private returns(Config memory) {
        if (config.priceFeed != address(0)) {
            return config;
        }

        vm.startBroadcast();
        MockV3Aggregator mockPriceFeed = new MockV3Aggregator({
            _decimals: 8, 
            _initialAnswer: 2000e8 // chainlink default ETH price is in 8 decimals
        });
        vm.stopBroadcast();

        return Config({
            priceFeed: address(mockPriceFeed),
            minimumUSDToFund: MINIMUM_USD_TO_FUND
        });
    }    

}