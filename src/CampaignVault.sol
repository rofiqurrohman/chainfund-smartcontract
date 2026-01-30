// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title CampaignVault
 * @notice Non-custodial vault for crowdfunding campaigns
 * @dev Holds IDRX tokens for a single campaign
 */
contract CampaignVault {
    using SafeERC20 for IERC20;

    // =============================================================
    //                           STORAGE
    // =============================================================

    address public immutable owner;
    address public immutable factory;
    IERC20 public immutable idrxToken;

    uint256 public immutable targetAmount;
    uint256 public immutable deadline;

    uint256 public totalRaised;
    bool public withdrawn;

    mapping(address => uint256) public contributions;
    address[] public investors;

    // =============================================================
    //                           EVENTS
    // =============================================================

    event Invested(address indexed investor, uint256 amount, uint256 totalRaised);
    event Withdrawn(address indexed owner, uint256 amount);
    event Refunded(address indexed investor, uint256 amount);

    // =============================================================
    //                           ERRORS
    // =============================================================

    error CampaignExpired();
    error CampaignNotExpired();
    error CampaignSuccessful();
    error CampaignFailed();
    error NotOwner();
    error AlreadyWithdrawn();
    error NoContribution();
    error ZeroAmount();
    error TargetNotReached();
    error AlreadyRefunded();

    // =============================================================
    //                         CONSTRUCTOR
    // =============================================================

    /**
     * @notice Initialize the campaign vault
     * @param _owner The owner (UMKM) of the campaign
     * @param _idrxToken The IDRX token address
     * @param _targetAmount The funding target in IDRX
     * @param _duration The duration in seconds from deployment
     */
    constructor(
        address _owner,
        address _idrxToken,
        uint256 _targetAmount,
        uint256 _duration
    ) {
        owner = _owner;
        factory = msg.sender;
        idrxToken = IERC20(_idrxToken);
        targetAmount = _targetAmount;
        deadline = block.timestamp + _duration;
    }

    // =============================================================
    //                       CORE FUNCTIONS
    // =============================================================

    /**
     * @notice Invest IDRX tokens into the campaign
     * @param amount The amount of IDRX to invest
     * @dev Investor must approve this contract first
     */
    function invest(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (block.timestamp >= deadline) revert CampaignExpired();

        // Transfer IDRX from investor to this vault
        idrxToken.safeTransferFrom(msg.sender, address(this), amount);

        // Track first-time investor
        if (contributions[msg.sender] == 0) {
            investors.push(msg.sender);
        }

        // Record contribution
        contributions[msg.sender] += amount;
        totalRaised += amount;

        emit Invested(msg.sender, amount, totalRaised);
    }

    /**
     * @notice Withdraw funds by campaign owner after successful campaign
     * @dev Only callable by owner after deadline if target is reached
     */
    function withdrawByOwner() external {
        if (msg.sender != owner) revert NotOwner();
        if (block.timestamp < deadline) revert CampaignNotExpired();
        if (totalRaised < targetAmount) revert TargetNotReached();
        if (withdrawn) revert AlreadyWithdrawn();

        withdrawn = true;
        uint256 amount = totalRaised;

        // Transfer all raised funds to owner
        idrxToken.safeTransfer(owner, amount);

        emit Withdrawn(owner, amount);
    }

    /**
     * @notice Claim refund if campaign failed
     * @dev Only callable after deadline if target not reached
     */
    function claimRefund() external {
        if (block.timestamp < deadline) revert CampaignNotExpired();
        if (totalRaised >= targetAmount) revert CampaignSuccessful();

        uint256 contribution = contributions[msg.sender];
        if (contribution == 0) revert NoContribution();

        // Reset contribution to prevent re-entrancy
        contributions[msg.sender] = 0;

        // Transfer contribution back to investor
        idrxToken.safeTransfer(msg.sender, contribution);

        emit Refunded(msg.sender, contribution);
    }

    // =============================================================
    //                       VIEW FUNCTIONS
    // =============================================================

    /**
     * @notice Check if campaign is still active
     */
    function isActive() external view returns (bool) {
        return block.timestamp < deadline;
    }

    /**
     * @notice Check if campaign reached its target
     */
    function isSuccessful() external view returns (bool) {
        return totalRaised >= targetAmount;
    }

    /**
     * @notice Get remaining time until deadline
     */
    function getRemainingTime() external view returns (uint256) {
        if (block.timestamp >= deadline) return 0;
        return deadline - block.timestamp;
    }

    /**
     * @notice Get campaign progress percentage (basis points)
     * @return Progress in basis points (10000 = 100%)
     */
    function getProgress() external view returns (uint256) {
        if (targetAmount == 0) return 0;
        return (totalRaised * 10000) / targetAmount;
    }

    /**
     * @notice Get number of investors
     */
    function getInvestorCount() external view returns (uint256) {
        return investors.length;
    }

    /**
     * @notice Get contribution of a specific investor
     */
    function getContribution(address investor) external view returns (uint256) {
        return contributions[investor];
    }

    /**
     * @notice Get campaign info
     */
    function getCampaignInfo()
        external
        view
        returns (
            address _owner,
            uint256 _targetAmount,
            uint256 _deadline,
            uint256 _totalRaised,
            bool _withdrawn,
            uint256 _investorCount
        )
    {
        return (
            owner,
            targetAmount,
            deadline,
            totalRaised,
            withdrawn,
            investors.length
        );
    }
}
