// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { AggregatorV3Interface } from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

library lPriceConverter {

    function getETHPrice(address _aggregator) internal view returns(uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(_aggregator);
        (
            /* uint80 roundId */,  
            int256 answer, 
            /* uint256 startedAt */ , 
            /* uint256 updatedAt */, 
            /* uint80 answeredInRound */
        ) = priceFeed.latestRoundData();

        /** 
         * note
         *
         * int256 answer
         * contains 8 decimals, as defined in AggregatorV3Interface.decimals()
         * 
         * multiply by 1e10 to return 18 decimals
         * because ETH has 18 decimals
         *
         */

        uint256 additionalDecimalsToAdd = 1 ether / ( 
            10 ** uint256(AggregatorV3Interface(_aggregator).decimals()) // 10 ** 8
        );
        
        return uint256(answer) * additionalDecimalsToAdd;
    }

    function getTotalETHPrice(address _aggregator, uint256 ethAmountInWei) internal view returns(uint256) {
        
        /** 
         * note
         * 
         * both getETHPrice() && ethAmountInWei contains 1e18
         *
         * divide them by 1e18 to returns a precise 1e18 decimals
         *
         */
        
        return ( 
            getETHPrice(_aggregator) * ethAmountInWei 
        ) / 1e18;
    }   

    function getVersion(address _aggregator) internal view returns(uint256) {
        return AggregatorV3Interface(_aggregator).version();
    }

}