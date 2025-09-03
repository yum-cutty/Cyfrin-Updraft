// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Script } from "forge-std/Script.sol";
import { SimpleStorage } from "../src/SimpleStorage.sol";
import { StorageFactory } from "../src/StorageFactory.sol";

contract DeploySimpleStorage is Script {

    function run() 
        external 
        returns(StorageFactory factory, SimpleStorage mainStorage) 
    {
        vm.startBroadcast();
        factory = new StorageFactory();
        
        factory.createSimpleStorageContract();
        mainStorage = SimpleStorage(factory.listOfSimpleStorage(0));

        vm.stopBroadcast();
    }

}