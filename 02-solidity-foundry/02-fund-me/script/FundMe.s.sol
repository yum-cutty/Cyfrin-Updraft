// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Script } from "forge-std/Script.sol";
import { FundMe } from "../src/FundMe.sol";
import { HelperConfig } from "./HelperConfig.s.sol";

contract DeployFundMe is Script {

    function run() public returns(FundMe, address) {

        HelperConfig config = new HelperConfig();
        HelperConfig.Config memory configStruct = config.getConfig();

        vm.startBroadcast(makeAddr("Owner"));
        FundMe fundMe = new FundMe({
            _minimumUSDToFund: configStruct.minimumUSDToFund,
            _aggregator: configStruct.priceFeed // ETH/USD Price Feed on Sepolia
        });
        vm.stopBroadcast();

        return (fundMe, configStruct.priceFeed);
    }

}