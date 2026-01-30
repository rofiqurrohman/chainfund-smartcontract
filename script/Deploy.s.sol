// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/CampaignFactory.sol";

/**
 * @title DeployScript
 * @notice Deploy CampaignFactory to Base network
 */
contract DeployScript is Script {
    function run() external {
        // Load environment variables
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address idrxToken = vm.envAddress("IDRX_TOKEN_ADDRESS");

        vm.startBroadcast(deployerPrivateKey);

        // Deploy CampaignFactory
        CampaignFactory factory = new CampaignFactory(idrxToken);

        console.log("CampaignFactory deployed at:", address(factory));
        console.log("IDRX Token:", idrxToken);

        vm.stopBroadcast();
    }
}
