// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/CampaignFactory.sol";
import "../src/CampaignVault.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title MockIDRX
 * @notice Mock IDRX token for testing
 */
contract MockIDRX is ERC20 {
    constructor() ERC20("IDRX Token", "IDRX") {
        _mint(msg.sender, 1_000_000_000 * 10 ** decimals());
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

/**
 * @title CampaignTest
 * @notice Unit tests for CampaignFactory and CampaignVault
 */
contract CampaignTest is Test {
    CampaignFactory public factory;
    MockIDRX public idrx;

    address public umkm = makeAddr("umkm");
    address public investor1 = makeAddr("investor1");
    address public investor2 = makeAddr("investor2");

    uint256 public constant TARGET_AMOUNT = 1_000_000 * 10 ** 18; // 1M IDRX
    uint256 public constant DURATION = 30 days;

    function setUp() public {
        // Deploy mock IDRX
        idrx = new MockIDRX();

        // Deploy factory
        factory = new CampaignFactory(address(idrx));

        // Fund investors
        idrx.mint(investor1, 500_000 * 10 ** 18);
        idrx.mint(investor2, 500_000 * 10 ** 18);
    }

    // =============================================================
    //                     FACTORY TESTS
    // =============================================================

    function testCreateCampaign() public {
        vm.prank(umkm);
        address campaign = factory.createCampaign(TARGET_AMOUNT, DURATION);

        assertTrue(campaign != address(0));
        assertTrue(factory.isValidCampaign(campaign));
        assertEq(factory.getCampaignCount(), 1);

        CampaignVault vault = CampaignVault(campaign);
        assertEq(vault.owner(), umkm);
        assertEq(vault.targetAmount(), TARGET_AMOUNT);
    }

    function testCreateCampaignZeroTarget() public {
        vm.prank(umkm);
        vm.expectRevert(CampaignFactory.InvalidTarget.selector);
        factory.createCampaign(0, DURATION);
    }

    function testCreateCampaignZeroDuration() public {
        vm.prank(umkm);
        vm.expectRevert(CampaignFactory.InvalidDuration.selector);
        factory.createCampaign(TARGET_AMOUNT, 0);
    }

    function testGetCampaignsByOwner() public {
        vm.startPrank(umkm);
        factory.createCampaign(TARGET_AMOUNT, DURATION);
        factory.createCampaign(TARGET_AMOUNT * 2, DURATION);
        vm.stopPrank();

        address[] memory campaigns = factory.getCampaignsByOwner(umkm);
        assertEq(campaigns.length, 2);
    }

    // =============================================================
    //                     INVESTMENT TESTS
    // =============================================================

    function testInvest() public {
        // Create campaign
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        uint256 investAmount = 100_000 * 10 ** 18;

        // Investor approves and invests
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, investAmount);
        campaign.invest(investAmount);
        vm.stopPrank();

        assertEq(campaign.totalRaised(), investAmount);
        assertEq(campaign.getContribution(investor1), investAmount);
        assertEq(campaign.getInvestorCount(), 1);
    }

    function testInvestMultipleInvestors() public {
        // Create campaign
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        uint256 amount1 = 100_000 * 10 ** 18;
        uint256 amount2 = 200_000 * 10 ** 18;

        // Investor 1
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, amount1);
        campaign.invest(amount1);
        vm.stopPrank();

        // Investor 2
        vm.startPrank(investor2);
        idrx.approve(campaignAddr, amount2);
        campaign.invest(amount2);
        vm.stopPrank();

        assertEq(campaign.totalRaised(), amount1 + amount2);
        assertEq(campaign.getInvestorCount(), 2);
    }

    function testInvestZeroAmount() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        vm.prank(investor1);
        vm.expectRevert(CampaignVault.ZeroAmount.selector);
        campaign.invest(0);
    }

    function testInvestAfterDeadline() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // Fast forward past deadline
        vm.warp(block.timestamp + DURATION + 1);

        vm.startPrank(investor1);
        idrx.approve(campaignAddr, 100_000 * 10 ** 18);
        vm.expectRevert(CampaignVault.CampaignExpired.selector);
        campaign.invest(100_000 * 10 ** 18);
        vm.stopPrank();
    }

    // =============================================================
    //                     WITHDRAW TESTS
    // =============================================================

    function testWithdrawByOwnerSuccess() public {
        // Create campaign
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // Fund fully
        idrx.mint(investor1, TARGET_AMOUNT);
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, TARGET_AMOUNT);
        campaign.invest(TARGET_AMOUNT);
        vm.stopPrank();

        // Fast forward past deadline
        vm.warp(block.timestamp + DURATION + 1);

        // Owner withdraws
        uint256 balanceBefore = idrx.balanceOf(umkm);
        vm.prank(umkm);
        campaign.withdrawByOwner();

        assertEq(idrx.balanceOf(umkm), balanceBefore + TARGET_AMOUNT);
        assertTrue(campaign.withdrawn());
    }

    function testWithdrawByNonOwner() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // Fast forward past deadline
        vm.warp(block.timestamp + DURATION + 1);

        vm.prank(investor1);
        vm.expectRevert(CampaignVault.NotOwner.selector);
        campaign.withdrawByOwner();
    }

    function testWithdrawBeforeDeadline() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        vm.prank(umkm);
        vm.expectRevert(CampaignVault.CampaignNotExpired.selector);
        campaign.withdrawByOwner();
    }

    function testWithdrawTargetNotReached() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // Invest less than target
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, 100_000 * 10 ** 18);
        campaign.invest(100_000 * 10 ** 18);
        vm.stopPrank();

        // Fast forward past deadline
        vm.warp(block.timestamp + DURATION + 1);

        vm.prank(umkm);
        vm.expectRevert(CampaignVault.TargetNotReached.selector);
        campaign.withdrawByOwner();
    }

    function testWithdrawAlreadyWithdrawn() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // Fund fully
        idrx.mint(investor1, TARGET_AMOUNT);
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, TARGET_AMOUNT);
        campaign.invest(TARGET_AMOUNT);
        vm.stopPrank();

        vm.warp(block.timestamp + DURATION + 1);

        vm.startPrank(umkm);
        campaign.withdrawByOwner();
        vm.expectRevert(CampaignVault.AlreadyWithdrawn.selector);
        campaign.withdrawByOwner();
        vm.stopPrank();
    }

    // =============================================================
    //                     REFUND TESTS
    // =============================================================

    function testClaimRefund() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        uint256 investAmount = 100_000 * 10 ** 18;

        // Invest
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, investAmount);
        campaign.invest(investAmount);
        vm.stopPrank();

        // Fast forward past deadline (campaign failed)
        vm.warp(block.timestamp + DURATION + 1);

        // Claim refund
        uint256 balanceBefore = idrx.balanceOf(investor1);
        vm.prank(investor1);
        campaign.claimRefund();

        assertEq(idrx.balanceOf(investor1), balanceBefore + investAmount);
        assertEq(campaign.getContribution(investor1), 0);
    }

    function testClaimRefundBeforeDeadline() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        vm.startPrank(investor1);
        idrx.approve(campaignAddr, 100_000 * 10 ** 18);
        campaign.invest(100_000 * 10 ** 18);

        vm.expectRevert(CampaignVault.CampaignNotExpired.selector);
        campaign.claimRefund();
        vm.stopPrank();
    }

    function testClaimRefundSuccessfulCampaign() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // Fund fully
        idrx.mint(investor1, TARGET_AMOUNT);
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, TARGET_AMOUNT);
        campaign.invest(TARGET_AMOUNT);
        vm.stopPrank();

        vm.warp(block.timestamp + DURATION + 1);

        vm.prank(investor1);
        vm.expectRevert(CampaignVault.CampaignSuccessful.selector);
        campaign.claimRefund();
    }

    function testClaimRefundNoContribution() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        vm.warp(block.timestamp + DURATION + 1);

        vm.prank(investor2);
        vm.expectRevert(CampaignVault.NoContribution.selector);
        campaign.claimRefund();
    }

    // =============================================================
    //                     VIEW FUNCTION TESTS
    // =============================================================

    function testGetProgress() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        // 50% progress
        uint256 halfAmount = TARGET_AMOUNT / 2;
        idrx.mint(investor1, halfAmount);
        vm.startPrank(investor1);
        idrx.approve(campaignAddr, halfAmount);
        campaign.invest(halfAmount);
        vm.stopPrank();

        assertEq(campaign.getProgress(), 5000); // 50% in basis points
    }

    function testIsActive() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        assertTrue(campaign.isActive());

        vm.warp(block.timestamp + DURATION + 1);
        assertFalse(campaign.isActive());
    }

    function testGetCampaignInfo() public {
        vm.prank(umkm);
        address campaignAddr = factory.createCampaign(TARGET_AMOUNT, DURATION);
        CampaignVault campaign = CampaignVault(campaignAddr);

        (
            address _owner,
            uint256 _targetAmount,
            uint256 _deadline,
            uint256 _totalRaised,
            bool _withdrawn,
            uint256 _investorCount
        ) = campaign.getCampaignInfo();

        assertEq(_owner, umkm);
        assertEq(_targetAmount, TARGET_AMOUNT);
        assertEq(_deadline, block.timestamp + DURATION);
        assertEq(_totalRaised, 0);
        assertFalse(_withdrawn);
        assertEq(_investorCount, 0);
    }
}
