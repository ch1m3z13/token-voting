// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import { console2 } from "../lib/forge-std/src/console2.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract Voting {
    // State variables
    IERC20 public token;
    uint256 public votingDeadline;
    
    uint256 public votesFor;
    uint256 public votesAgainst;
    
    // Track who has voted
    mapping(address => bool) public hasVoted;
    
    // Track vote direction for each voter (true = For, false = Against)
    mapping(address => bool) public voteDirection;
    
    // Track vote weight for each voter
    mapping(address => uint256) public voteWeight;
    
    // Events
    event VoteCasted(address voter, bool vote, uint256 weight);
    event VotesRemoved(address voter, uint256 weight);
    
    /**
     * @dev Constructor
     * @param _tokenAddress Address of the DRT token contract
     * @param _votingPeriod Duration in seconds for which voting is open
     */
    constructor(address _tokenAddress, uint256 _votingPeriod) {
        token = IERC20(_tokenAddress);
        votingDeadline = block.timestamp + _votingPeriod;
    }
    
    /**
     * @dev Cast a vote on the proposal
     * @param _vote True for "For", false for "Against"
     */
    function vote(bool _vote) external {
        // Check that caller has tokens
        uint256 balance = token.balanceOf(msg.sender);
        require(balance > 0, "No tokens to vote with");
        
        // Check that voting period hasn't ended
        require(block.timestamp <= votingDeadline, "Voting period has ended");
        
        // Check that caller hasn't already voted
        require(!hasVoted[msg.sender], "Already voted");
        
        // Mark as voted and record their vote direction and weight
        hasVoted[msg.sender] = true;
        voteDirection[msg.sender] = _vote;
        voteWeight[msg.sender] = balance;
        
        // Add weight to appropriate tally
        if (_vote) {
            votesFor += balance;
        } else {
            votesAgainst += balance;
        }
        
        // Emit event
        emit VoteCasted(msg.sender, _vote, balance);
    }
    
    /**
     * @dev Remove votes from an address (called by token contract on transfer)
     * @param from Address whose votes should be removed
     */
    function removeVotes(address from) external {
        // Only the token contract can call this
        require(msg.sender == address(token), "Only token contract can remove votes");
        
        // Only proceed if the address has voted
        if (hasVoted[from]) {
            // Get their current token balance (before transfer)
            uint256 balance = token.balanceOf(from);
            
            // Remove their votes from the appropriate tally
            if (voteDirection[from]) {
                votesFor -= balance;
            } else {
                votesAgainst -= balance;
            }
            
            // Emit event
            emit VotesRemoved(from, balance);
            
            // Reset their voting status
            hasVoted[from] = false;
            voteWeight[from] = 0;
        }
    }
    
    /**
     * @dev Get the result of the vote
     * @return True if proposal passes (more votes for than against), false otherwise
     */
    function getResult() external view returns (bool) {
        // Check that voting period has ended
        require(block.timestamp > votingDeadline, "Voting period not over yet");
        
        // Return true if simple majority is reached
        return votesFor > votesAgainst;
    }
}