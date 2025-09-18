// Raffle:
// a means of raising money by selling numbered tickets, one or some of which 
// are subsequently drawn at random, the holder or holders of such tickets 
// winning a prize.

// note
// VRF --> Verifiable Random Function

// SPDX-License-Identifier: MIT
pragma solidity 0.8.29;

import { VRFConsumerBaseV2Plus } from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import { VRFV2PlusClient } from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import { AutomationCompatible } from "@chainlink/contracts/src/v0.8/automation/AutomationCompatible.sol";

contract Raffle is VRFConsumerBaseV2Plus {

    event RaffleEntered(address indexed player);
    event RandomnessId(uint256 indexed requestId);
    event RaffleStarts(uint256 indexed gameId, uint256 indexed startTime);
    event RaffleWinner(uint256 indexed gameId, address indexed winner, uint256 indexed timeAnnounced);

    error Raffle__IncorrectEntranceFee();
    error Raffle__AlreadyEntered();
    error Raffle__CallFailed();
    error Raffle__Unauthorized();
    error Raffle__NotEnded();
    error Raffle__Ended();
    error Raffle__NotNow();

    /*//////////////////////////////////////////////////////////////
                             STATE VARIABLE
    //////////////////////////////////////////////////////////////*/    

    bytes32 private immutable i_keyHash;
    uint256 private immutable i_subscriptionId;
    uint32 private immutable i_callbackGasLimit;
    uint16 private constant REQUEST_CONFIRMATIONS = 3; // 1 blocks
    uint32 private constant NUM_WORDS = 1; // how many random number to request

    address private immutable i_owner;
    uint256 private immutable i_entranceFee; // raffle entrance fee
    uint256 private constant INTERVAL = 2 weeks; // raffle duration in seconds

    uint256 private s_GameId; // current raffle game round
    address[] private s_players; // all players in the current `s_GameId` raffle
    address[] private s_winners; // all the past winners, array.length being the `s_GameId` of past raffles
    mapping(uint256 _gameId => mapping(address _player => bool _entered)) private s_RaffleList;

    struct interactionTime {
        uint256 lastStartTime; // last raffle start time, 0 means not started
        uint256 lastInteractionTime; // last interaction time, could be started or ended
    }
    interactionTime private s_interaction;
    
    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/    

    constructor(
        uint256 entranceFee, 
        address vrfCoordinatorContract,
        bytes32 keyHash,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinatorContract) {
        i_entranceFee = entranceFee;
        i_owner = msg.sender;
        i_keyHash = keyHash;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;

        // instantly start upon deployment
        interactionTime storage interaction = s_interaction;
        interaction.lastStartTime = block.timestamp;
        interaction.lastInteractionTime = block.timestamp;        
    }

    /*//////////////////////////////////////////////////////////////
                              ENTER RAFFLE
    //////////////////////////////////////////////////////////////*/

    function enterRaffle() external payable {
        require(msg.value >= i_entranceFee, Raffle__IncorrectEntranceFee());
        require(!s_RaffleList[s_GameId][msg.sender], Raffle__AlreadyEntered());
        require(isRaffleStarted(), Raffle__Ended());

        s_RaffleList[s_GameId][msg.sender] = true;
        s_players.push(msg.sender);

        emit RaffleEntered(msg.sender);
    } 

    /*//////////////////////////////////////////////////////////////
                           START CLOSE RAFFLE
    //////////////////////////////////////////////////////////////*/ 

    function checkUpKeep() 
        public
        view 
        returns(bool upKeepNeeded, bytes memory /* performData */)
    {
        return(
            block.timestamp - s_interaction.lastInteractionTime >= INTERVAL,
            ""
        );
    } 

    function performUpKeep(bytes calldata /* performData */) external {
        (bool change, ) = checkUpKeep();
        require(change, Raffle__NotNow());
        _toggleRaffleState();
    }

    function _toggleRaffleState() private {
        interactionTime storage interaction = s_interaction;

        interaction.lastStartTime = interaction.lastStartTime == 0 ? block.timestamp : 0;
        interaction.lastInteractionTime = block.timestamp;

        if (interaction.lastStartTime == 0) {
            uint totalParticipant = s_players.length;

            // no participant
            if (totalParticipant == 0) {
                _appendWinner(type(uint256).max);
                return;
            }
            // one participant
            if (totalParticipant == 1) {
                _appendWinner(0);
                return;
            }

            _chooseWinner();
            return;
        }

        emit RaffleStarts(s_GameId, block.timestamp);
    }    

    /*//////////////////////////////////////////////////////////////
                              PICK WINNER
    //////////////////////////////////////////////////////////////*/

    function _chooseWinner() private {

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: i_keyHash,
                subId: i_subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: i_callbackGasLimit,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: false
                    })
                )
            })
        );

        emit RandomnessId(requestId);

    }    

    function fulfillRandomWords(uint256 /* requestId */, uint256[] calldata randomWords) 
        internal 
        override(VRFConsumerBaseV2Plus)
    {
        _appendWinner(randomWords[0] % s_players.length);
    }

    function _appendWinner(uint256 winnerIndex) private {
        // no winner
        if (winnerIndex == type(uint256).max) {
            s_winners.push(address(0));
            emit RaffleWinner(s_GameId++, address(0), block.timestamp);
            return;
        }

        address winner = s_players[winnerIndex];
        s_players = new address[](0);
        s_winners.push(winner);

        // contract address is strictly not allowed :D
        // if caught, no reward will be sent
        if (winner.code.length == 0) {
            uint256 withdrawAmount = address(this).balance / 2;
            (bool sent, ) = payable(winner).call{value: withdrawAmount}("");
            require(sent, Raffle__CallFailed());
            (sent, ) = i_owner.call{value: withdrawAmount}("");
            require(sent, Raffle__CallFailed());
        } else {
            (bool sent, ) = i_owner.call{value: address(this).balance}("");
            require(sent, Raffle__CallFailed());
        }

        emit RaffleWinner(s_GameId++, winner, block.timestamp);
    }

    /*//////////////////////////////////////////////////////////////
                                 GETTER
    //////////////////////////////////////////////////////////////*/

    function getKeyHash() external view returns(bytes32) {
        return i_keyHash;
    } 
    function getSubscriptionId() external view returns(uint256) {
        return i_subscriptionId;
    }
    function getCallbackGasLimit() external view returns(uint32) {
        return i_callbackGasLimit;
    }
    function getRequestConfirmations() external pure returns(uint32) {
        return REQUEST_CONFIRMATIONS;
    }
    function getNumWords() external pure returns(uint32) {
        return NUM_WORDS;
    }
    function getOwner() external view returns(address) {
        return i_owner;
    }
    function getEntranceFee() external view returns(uint256) {
        return i_entranceFee;
    }
    function getGameInterval() external pure returns(uint256) {
        return INTERVAL;
    }
    function getCurrentGameId() external view returns(uint256) {
        return s_GameId;
    }
    function getCurrentExistingPlayers() external view returns(address[] memory) {
        return s_players;
    }
    function getWinners() external view returns(address[] memory) {
        return s_winners;
    }
    function isEntered(uint gameId, address player) external view returns(bool) {
        return s_RaffleList[gameId][player];
    }
    function isRaffleStarted() public view returns(bool) {
        interactionTime memory interaction = s_interaction;
        return interaction.lastStartTime != 0 && block.timestamp - interaction.lastStartTime <= INTERVAL;
    }
    
}