// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

// @title StakingRewards for Royalcoin (XVII)
contract StakingRewards is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable token;

    uint256 public duration;
    uint256 public finishAt;
    uint256 public updatedAt;
    uint256 public rewardRate;
    uint256 public rewardPerTokenStored;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => uint256) public userRewardPerTokenPaid;
    mapping(address => uint256) public rewards;

    event Staked(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event RewardPaid(address indexed user, uint256 reward);
    event RewardAdded(uint256 amount, uint256 duration);

    error ZeroAddress();
    error ZeroAmount();
    error InvalidDuration();
    error ZeroRewardRate();
    error RewardsStillActive();
    error InsufficientBalance();

    constructor(IERC20 _token, uint256 _duration) Ownable(msg.sender) {
        if (address(_token) == address(0)) revert ZeroAddress();
        if (_duration == 0) revert InvalidDuration();
        token = _token;
        duration = _duration;
    }

    modifier updateReward(address account) {
        rewardPerTokenStored = rewardPerToken();
        updatedAt = lastTimeRewardApplicable();
        if (account != address(0)) {
            rewards[account] = earned(account);
            userRewardPerTokenPaid[account] = rewardPerTokenStored;
        }
        _;
    }

    function lastTimeRewardApplicable() public view returns (uint256) {
        // forge-lint: disable-next-line(block-timestamp)
        return block.timestamp < finishAt ? block.timestamp : finishAt;
    }

    function rewardPerToken() public view returns (uint256) {
        if (totalSupply == 0) {
            return rewardPerTokenStored;
        }
        return rewardPerTokenStored + ((lastTimeRewardApplicable() - updatedAt) * rewardRate * 1e18) / totalSupply;
    }

    function earned(address account) public view returns (uint256) {
        return (balanceOf[account] * (rewardPerToken() - userRewardPerTokenPaid[account])) / 1e18 + rewards[account];
    }

    function stake(uint256 amount) external nonReentrant updateReward(msg.sender) {
        if (amount == 0) revert ZeroAmount();
        totalSupply += amount;
        balanceOf[msg.sender] += amount;
        emit Staked(msg.sender, amount);

        token.safeTransferFrom(msg.sender, address(this), amount);
    }

    function withdraw(uint256 amount) external nonReentrant updateReward(msg.sender) {
        if (amount == 0) revert ZeroAmount();
        if (amount > balanceOf[msg.sender]) revert InsufficientBalance();
        totalSupply -= amount;
        balanceOf[msg.sender] -= amount;
        emit Withdrawn(msg.sender, amount);

        token.safeTransfer(msg.sender, amount);
    }

    function getReward() external nonReentrant updateReward(msg.sender) {
        uint256 reward = rewards[msg.sender];
        // slither-disable-next-line incorrect-equality
        if (reward == 0) revert ZeroAmount();
        rewards[msg.sender] = 0;
        emit RewardPaid(msg.sender, reward);

        token.safeTransfer(msg.sender, reward);
    }

    function setDuration(uint256 _duration) external onlyOwner {
        if (_duration == 0) revert InvalidDuration();
        // forge-lint: disable-next-line(block-timestamp)
        if (block.timestamp < finishAt) revert RewardsStillActive();
        duration = _duration;
    }

    function notifyRewardAmount(uint256 amount) external nonReentrant onlyOwner updateReward(address(0)) {
        if (amount == 0) revert ZeroAmount();
        // forge-lint: disable-next-line(block-timestamp)
        if (block.timestamp >= finishAt) {
            rewardRate = amount / duration;
        } else {
            uint256 remaining = (finishAt - block.timestamp) * rewardRate;
            rewardRate = (amount + remaining) / duration;
        }
        // slither-disable-next-line incorrect-equality
        if (rewardRate == 0) revert ZeroRewardRate();

        finishAt = block.timestamp + duration;
        updatedAt = block.timestamp;

        emit RewardAdded(amount, duration);

        token.safeTransferFrom(msg.sender, address(this), amount);
    }
}
