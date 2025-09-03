// SPDX-License-Identifier: MIT
pragma solidity 0.8.29;

import { SimpleStorage } from "./SimpleStorage.sol";

contract StorageFactory {

    address[] public listOfSimpleStorage;

    function createSimpleStorageContract() public {
        SimpleStorage simpleStorage = new SimpleStorage();
        listOfSimpleStorage.push(address(simpleStorage));
    }

    function sfStore(uint256 _simpleStorageIndex, uint256 _newSimpleStorageNumber) public {
        SimpleStorage(listOfSimpleStorage[_simpleStorageIndex]).store(_newSimpleStorageNumber);
    }

    function sfGetter(uint256 _simpleStorageIndex) external view returns(uint256) {
        return SimpleStorage(listOfSimpleStorage[_simpleStorageIndex]).retrieve();       
    }

}