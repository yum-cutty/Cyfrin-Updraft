// SPDX-License-Identifier: MIT

// solidity version
pragma solidity 0.8.29;

contract SimpleStorage {

    /**
     * ----------------
     * Basic Data Types
     * ----------------
     *
     * 1. boolean
     *    - true/false
     *
     * 2. uint
     *    - unsigned integer (+ve)
     *    - uint8 = 0 <--> 2^8 - 1
     *    - uint16 = 0 <--> 2^16 - 1
     *    - uint32 = 0 <--> 2^32 - 1
     *    - uint64 = 0 <--> 2^64 - 1
     *    - uint128 = 0 <--> 2^128 - 1
     *    - uint256 = 0 <--> 2^256 - 1
     *
     * 3. int
     *    - signed integer (+ve/-ve)
     *    - int8 = -2^(8-1) <--> 2^(8-1) - 1
     *    - int16 = -2^(16-1) <--> 2^(16-1) - 1
     *    - int32 = -2^(32-1) <--> 2^(32-1) - 1
     *    - int64 = -2^(64-1) <--> 2^(64-1) - 1
     *    - int128 = -2^(128-1) <--> 2^(128-1) - 1
     *    - int256 = -2^(256-1) <--> 2^(256-1) - 1
     *
     * 4. string
     *    - "text"
     *
     * 5. address
     *    - 20 bytes ethereum address
     *    - 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
     *
     * 6. fixed-size bytes
     *    - bytes1 --> 1 byte (8 bits)
     *    - bytes2 --> 2 bytes (16 bits)
     *    - bytes4 --> 4 bytes (32 bits)
     *    - bytes8 --> 8 bytes (64 bits)
     *    - bytes16 --> 16 bytes (128 bits)
     *    - bytes20 --> 20 bytes (160 bits)
     *    - bytes32 --> 32 bytes (256 bits)
     *
     * 7. dynamic bytes
     *    - bytes
     *
     */

    uint256 favoriteNumber; // 0 by default

    /**
     *
     * index :  0,  1,   2, ... 
     * array : [2, 56, 100, ...]
     *
     */ 

    struct Person {
        string name;
        uint256 favoriteNumber;
    }
    // Person public myFriend1 = Person({ name: "Bob", favoriteNumber: 100 });
    // Person public myFriend2 = Person({ name: "John", favoriteNumber: 40 });
    // Person public myFriend3 = Person({ name: "Alice", favoriteNumber: 8 });
    Person[] public listOfPeople;

    mapping(string => uint256) public nameToFavoriteNumber;

    function store(uint256 _favoriteNumber) public virtual {
        favoriteNumber = _favoriteNumber;
    }

    function retrieve() external view returns(uint256) {
        return favoriteNumber;
    }

    function addPerson( /* string memory _name */ string calldata _name, uint256 _favoriteNumber) external {
        // _name = "Joans";

        listOfPeople.push(
            Person({ 
                name: _name, 
                favoriteNumber: _favoriteNumber 
            })
        );
        
        nameToFavoriteNumber[_name] = _favoriteNumber;
    } 

}