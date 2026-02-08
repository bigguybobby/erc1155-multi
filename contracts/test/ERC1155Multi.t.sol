// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/ERC1155Multi.sol";

contract ERC1155MultiTest is Test {
    ERC1155Multi nft;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        nft = new ERC1155Multi("MultiToken", "MT");
        nft.mint(alice, 100, 100);
        nft.mint(alice, 101, 50);
    }

    // ─── Mint ────────────────────────────────────────────────────────
    function test_mint() public view {
        assertEq(nft.balanceOf(100, alice), 100);
        assertEq(nft.totalSupply(100), 100);
    }

    function test_mint_zeroAddr() public {
        vm.expectRevert(bytes("zero address"));
        nft.mint(address(0), 0, 10);
    }

    function test_mint_zeroAmount() public {
        vm.expectRevert(bytes("zero amount"));
        nft.mint(alice, 100, 0);
    }

    function test_mint_notOwner() public {
        vm.prank(alice);
        vm.expectRevert(bytes("not owner"));
        nft.mint(alice, 100, 10);
    }

    // ─── Mint Batch ──────────────────────────────────────────────────
    function test_mintBatch() public {
        uint256[] memory ids = new uint256[](2);
        uint256[] memory amounts = new uint256[](2);
        ids[0] = 5; ids[1] = 6;
        amounts[0] = 10; amounts[1] = 20;
        nft.mintBatch(bob, ids, amounts);
        assertEq(nft.balanceOf(5, bob), 10);
        assertEq(nft.balanceOf(6, bob), 20);
    }

    function test_mintBatch_empty() public {
        uint256[] memory ids = new uint256[](0);
        uint256[] memory amounts = new uint256[](0);
        vm.expectRevert(bytes("empty"));
        nft.mintBatch(bob, ids, amounts);
    }

    function test_mintBatch_mismatch() public {
        uint256[] memory ids = new uint256[](1);
        uint256[] memory amounts = new uint256[](2);
        vm.expectRevert(bytes("length mismatch"));
        nft.mintBatch(bob, ids, amounts);
    }

    // ─── Transfer ────────────────────────────────────────────────────
    function test_transfer() public {
        vm.prank(alice);
        nft.safeTransferFrom(alice, bob, 100, 30, "");
        assertEq(nft.balanceOf(100, alice), 70);
        assertEq(nft.balanceOf(100, bob), 30);
    }

    function test_transfer_notAuthorized() public {
        vm.prank(bob);
        vm.expectRevert(bytes("not authorized"));
        nft.safeTransferFrom(alice, bob, 100, 10, "");
    }

    function test_transfer_zeroAddr() public {
        vm.prank(alice);
        vm.expectRevert(bytes("zero address"));
        nft.safeTransferFrom(alice, address(0), 0, 10, "");
    }

    function test_transfer_insufficient() public {
        vm.prank(alice);
        vm.expectRevert(bytes("insufficient"));
        nft.safeTransferFrom(alice, bob, 100, 999, "");
    }

    function test_transfer_approved() public {
        vm.prank(alice);
        nft.setApprovalForAll(bob, true);
        vm.prank(bob);
        nft.safeTransferFrom(alice, bob, 100, 10, "");
        assertEq(nft.balanceOf(100, bob), 10);
    }

    // ─── Batch Transfer ──────────────────────────────────────────────
    function test_batchTransfer() public {
        uint256[] memory ids = new uint256[](2);
        uint256[] memory amounts = new uint256[](2);
        ids[0] = 100; ids[1] = 101;
        amounts[0] = 10; amounts[1] = 5;
        vm.prank(alice);
        nft.safeBatchTransferFrom(alice, bob, ids, amounts, "");
        assertEq(nft.balanceOf(100, bob), 10);
        assertEq(nft.balanceOf(101, bob), 5);
    }

    // ─── Burn ────────────────────────────────────────────────────────
    function test_burn() public {
        vm.prank(alice);
        nft.burn(alice, 100, 20);
        assertEq(nft.balanceOf(100, alice), 80);
        assertEq(nft.totalSupply(100), 80);
    }

    function test_burn_notAuthorized() public {
        vm.prank(bob);
        vm.expectRevert(bytes("not authorized"));
        nft.burn(alice, 100, 10);
    }

    function test_burn_zero() public {
        vm.prank(alice);
        vm.expectRevert(bytes("zero amount"));
        nft.burn(alice, 100, 0);
    }

    // ─── Views ───────────────────────────────────────────────────────
    function test_balanceOfBatch() public view {
        address[] memory owners = new address[](2);
        uint256[] memory ids = new uint256[](2);
        owners[0] = alice; owners[1] = alice;
        ids[0] = 100; ids[1] = 101;
        uint256[] memory bals = nft.balanceOfBatch(owners, ids);
        assertEq(bals[0], 100);
        assertEq(bals[1], 50);
    }

    function test_uri() public {
        nft.setURI(0, "ipfs://token0");
        assertEq(nft.uri(0), "ipfs://token0");
    }

    function test_supportsInterface() public view {
        assertTrue(nft.supportsInterface(0xd9b67a26)); // ERC1155
        assertTrue(nft.supportsInterface(0x01ffc9a7)); // ERC165
    }

    // ─── Create ──────────────────────────────────────────────────────
    function test_create() public {
        uint256 id = nft.create("ipfs://new", 1000, alice);
        assertEq(nft.balanceOf(id, alice), 1000);
        assertEq(nft.uri(id), "ipfs://new");
    }

    function test_create_noSupply() public {
        uint256 id = nft.create("ipfs://empty", 0, address(0));
        assertEq(nft.uri(id), "ipfs://empty");
    }

    function test_metadata() public view {
        assertEq(nft.name(), "MultiToken");
        assertEq(nft.symbol(), "MT");
    }
}
