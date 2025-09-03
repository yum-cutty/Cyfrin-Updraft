// SPDX-License-Identifier: MIT
pragma solidity 0.8.29;

/**
 * 1. Get Funds From User
 *    --> Must fund minimum ETH in USD
 * 2. Withdraw Funds
 */

/**
 * I LOVE LOOPIES !! 
 * DoS and FrontRunning issues may exist :D
 */

import { lPriceConverter } from "./lPriceConverter.sol";

contract FundMe {
    using lPriceConverter for address;

    error NotEnoughETHSent();
    error WithdrawalExceedingBalance();
    error TransferFailed();
    error notOwner();
    error zeroAmount();

    bytes[] public s_funders;

    // https://docs.chain.link/data-feeds/price-feeds/addresses?page=1&testnetPage=1
    address public immutable i_aggregator;
    address immutable public i_owner;
    uint256 immutable public i_minimumUSD;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/    

    constructor(uint256 _minimumUSDToFund, address _aggregator) {
        i_owner = msg.sender;
        i_minimumUSD = _minimumUSDToFund;
        i_aggregator = _aggregator;
    }

    /*//////////////////////////////////////////////////////////////
                                  FUND
    //////////////////////////////////////////////////////////////*/    

    function fund() external payable {
        require(i_aggregator.getTotalETHPrice(msg.value) >= i_minimumUSD, NotEnoughETHSent());
        _updateFunder(msg.sender, msg.value, false);
    }

    /*//////////////////////////////////////////////////////////////
                         WITHDRAWWAL - FUNDER
    //////////////////////////////////////////////////////////////*/    

    function funderWithdraw(uint256 _amount) external {
        require(_amount > 0, zeroAmount());

        (, uint256 maxAmount,) = getFundedAmount(msg.sender);
        uint256 amountToWithdraw = _amount == type(uint256).max ? maxAmount : _amount;

        require(amountToWithdraw <= maxAmount, WithdrawalExceedingBalance());
        _updateFunder(msg.sender, maxAmount - amountToWithdraw, true);

        (bool sent, ) = msg.sender.call{value: amountToWithdraw}("");
        require(sent, TransferFailed());
    }

    /*//////////////////////////////////////////////////////////////
                           WITHDRAW - OWNER
    //////////////////////////////////////////////////////////////*/    

    function ownerWithdraw() external {
        require(i_owner == msg.sender, notOwner());

        s_funders = new bytes[](0);

        (bool sent, ) = msg.sender.call{value: address(this).balance}("");
        require(sent, TransferFailed());
    }

    /*//////////////////////////////////////////////////////////////
                                INTERNAL
    //////////////////////////////////////////////////////////////*/

    function _updateFunder(address _funder, uint256 _amount, bool isSet) internal {
        (uint256 index, uint256 fundedAmount, uint256 len) = getFundedAmount(_funder);
        fundedAmount = isSet ? _amount : fundedAmount + _amount;

        if (index != type(uint256).max) {
            s_funders[index] = s_funders[len - 1];
            s_funders.pop();
        }
            
        if (fundedAmount > 0) {
            s_funders.push(
                abi.encode(_funder, fundedAmount)
            );
        }
    }

    /*//////////////////////////////////////////////////////////////
                                 GETTER
    //////////////////////////////////////////////////////////////*/    

    function getFundedAmount(address _funder) public view returns(uint256, uint256, uint256) {
        // note
        // return (index, fundedAmount, total funders)
        // if index not found, meaning this funder has no prior funding, return type(uint256).max
        
        uint256 len = s_funders.length;
        address Funder;
        uint256 FundedAmount;
        
        for (uint256 i = 0; i < len;) {
            (Funder, FundedAmount) = abi.decode(
                s_funders[i], 
                (address, uint256)
            );

            if (Funder == _funder) {
                return (i, FundedAmount, len);
            }

            unchecked {
                ++i;
            }
        }

        return (type(uint256).max, 0, len);
    }

    function getVersion() public view returns(uint256) {
        return i_aggregator.getVersion();
    }    

}