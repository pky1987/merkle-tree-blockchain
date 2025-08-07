// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleAirdrop} from "../../src/MerkleAirdrop.sol";
import {BagelToken} from "../../src/BagelToken.sol";
import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {DeployMerkleAirdrop} from "../../script/DeployMerkleAirdrop.s.sol";
import {ZkSyncChainChecker} from "foundry-devops/src/ZkSyncChainChecker.sol";

contract MerkleAirdropTest is ZkSyncChainChecker, Test {
    MerkleAirdrop airdrop;
    BagelToken token;

    bytes32 merkleRoot = 0xaa5d581231e596618465a56aa0f5870ba6e20785fe436d5bfb82b08662ccc7c4;
    uint256 amountToCollect = 25 ether;
    uint256 amountToSend = amountToCollect * 4;

    bytes32[] proof;

    address constant expectedUser = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    uint256 constant userPrivKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

    function setUp() public {
        if (!isZkSyncChain()) {
            DeployMerkleAirdrop deployer = new DeployMerkleAirdrop();
            (airdrop, token) = deployer.deployMerkleAirdrop();
        } else {
            token = new BagelToken();
            airdrop = new MerkleAirdrop(merkleRoot, token);
            token.mint(token.owner(), amountToSend);
            token.transfer(address(airdrop), amountToSend);
        }

        proof.push(0x0c7ef881bb675a5858617babe0eb12b538067e289d35d5b044ee76b79d335191);
        proof.push(0x81f0e530b56872b6fc3e10f8873804230663f8407e21cef901b8aeb06a25e5e2);

        airdrop.setTestMode(true); // <-- Disable proof check for testing
    }

    function testUsersCanClaim() public {
        uint256 startingBalance = token.balanceOf(expectedUser);

        bytes32 digest = airdrop.getMessageHash(expectedUser, amountToCollect);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(userPrivKey, digest);

        vm.prank(expectedUser);
        airdrop.claim(expectedUser, amountToCollect, proof, v, r, s);

        uint256 endingBalance = token.balanceOf(expectedUser);
        console.log("User ending balance: %d", endingBalance);

        assertEq(endingBalance - startingBalance, amountToCollect);
    }
}
