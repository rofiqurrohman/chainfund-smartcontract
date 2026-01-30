// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./CampaignVault.sol";

/**
 * @title CampaignFactory
 * @notice Factory contract for creating crowdfunding campaigns
 * @dev Deploys new CampaignVault contracts
 */
contract CampaignFactory {
    // =============================================================
    //                           STORAGE
    // =============================================================

    address public immutable idrxToken;

    address[] public campaigns;
    mapping(address => address[]) public campaignsByOwner;
    mapping(address => bool) public isCampaign;

    // =============================================================
    //                           EVENTS
    // =============================================================

    event CampaignCreated(
        address indexed campaign,
        address indexed owner,
        uint256 targetAmount,
        uint256 duration,
        uint256 deadline
    );

    // =============================================================
    //                           ERRORS
    // =============================================================

    error InvalidTarget();
    error InvalidDuration();

    // =============================================================
    //                         CONSTRUCTOR
    // =============================================================

    /**
     * @notice Initialize factory with IDRX token address
     * @param _idrxToken The IDRX ERC-20 token address
     */
    constructor(address _idrxToken) {
        idrxToken = _idrxToken;
    }

    // =============================================================
    //                       CORE FUNCTIONS
    // =============================================================

    /**
     * @notice Create a new crowdfunding campaign
     * @param targetAmount The funding target in IDRX tokens
     * @param duration Campaign duration in seconds
     * @return campaign The address of the newly created CampaignVault
     */
    function createCampaign(
        uint256 targetAmount,
        uint256 duration
    ) external returns (address campaign) {
        if (targetAmount == 0) revert InvalidTarget();
        if (duration == 0) revert InvalidDuration();

        // Deploy new CampaignVault
        CampaignVault vault = new CampaignVault(
            msg.sender,
            idrxToken,
            targetAmount,
            duration
        );

        campaign = address(vault);

        // Record campaign
        campaigns.push(campaign);
        campaignsByOwner[msg.sender].push(campaign);
        isCampaign[campaign] = true;

        emit CampaignCreated(
            campaign,
            msg.sender,
            targetAmount,
            duration,
            block.timestamp + duration
        );

        return campaign;
    }

    // =============================================================
    //                       VIEW FUNCTIONS
    // =============================================================

    /**
     * @notice Get total number of campaigns
     */
    function getCampaignCount() external view returns (uint256) {
        return campaigns.length;
    }

    /**
     * @notice Get all campaigns
     */
    function getCampaigns() external view returns (address[] memory) {
        return campaigns;
    }

    /**
     * @notice Get campaigns by owner
     */
    function getCampaignsByOwner(
        address owner
    ) external view returns (address[] memory) {
        return campaignsByOwner[owner];
    }

    /**
     * @notice Get campaign count by owner
     */
    function getCampaignCountByOwner(
        address owner
    ) external view returns (uint256) {
        return campaignsByOwner[owner].length;
    }

    /**
     * @notice Check if an address is a valid campaign
     */
    function isValidCampaign(address campaign) external view returns (bool) {
        return isCampaign[campaign];
    }

    /**
     * @notice Get paginated campaigns
     * @param offset Starting index
     * @param limit Number of campaigns to return
     */
    function getCampaignsPaginated(
        uint256 offset,
        uint256 limit
    ) external view returns (address[] memory result) {
        uint256 total = campaigns.length;
        if (offset >= total) {
            return new address[](0);
        }

        uint256 end = offset + limit;
        if (end > total) {
            end = total;
        }

        result = new address[](end - offset);
        for (uint256 i = offset; i < end; i++) {
            result[i - offset] = campaigns[i];
        }

        return result;
    }
}
