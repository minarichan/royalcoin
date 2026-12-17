// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {TokenVesting} from "../src/TokenVesting.sol";

contract DeployVesting is Script {
    IERC20 constant TOKEN = IERC20(0x1b61E824295E5593863DD6995a430fb5b1BDBD9e);
    uint256 constant AMOUNT = 10_000 * 10 ** 18;
    uint64 constant CLIFF = 10 minutes;
    uint64 constant DURATION = 1 hours;

    function run() external returns (TokenVesting vesting) {
        // forge-lint: disable-next-line(unsafe-typecast)
        uint64 start = uint64(block.timestamp);

        vm.startBroadcast();
        vesting = new TokenVesting(TOKEN, msg.sender, start, CLIFF, DURATION);
        bool ok = TOKEN.transfer(address(vesting), AMOUNT);
        require(ok, "funding failed");
        vm.stopBroadcast();

        console.log("TokenVesting deployed at:", address(vesting));
    }
}
