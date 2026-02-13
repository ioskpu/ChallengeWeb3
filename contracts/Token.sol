// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  // IERC20
  mapping(address => mapping(address => uint256)) public override allowance;

  address[] private holders;
  mapping(address => bool) private isHolder;

  mapping(address => uint256) private withdrawableDividend;
  
  function transfer(address to, uint256 value) external override returns (bool) {
    require(balanceOf[msg.sender] >= value, "Insufficient balance");

    balanceOf[msg.sender] = balanceOf[msg.sender].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _updateHolders(msg.sender);
    _updateHolders(to);

    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    allowance[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    require(balanceOf[from] >= value, "Insufficient balance");
    require(allowance[from][msg.sender] >= value, "Not allowed");

    allowance[from][msg.sender] = allowance[from][msg.sender].sub(value);

    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _updateHolders(from);
    _updateHolders(to);

    return true;
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0, "No ETH sent");

    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);

    _updateHolders(msg.sender);
  }


  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];
    require(amount > 0, "No tokens");

    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);

    _updateHolders(msg.sender);

    (bool success, ) = dest.call{value: amount}("");
    require(success, "Transfer failed");
  }

  function _updateHolders(address account) internal {
    if (balanceOf[account] > 0 && !isHolder[account]) {
        isHolder[account] = true;
        holders.push(account);
    } else if (balanceOf[account] == 0 && isHolder[account]) {
        isHolder[account] = false;
        // Remove from holders array
        for (uint256 i = 0; i < holders.length; i++) {
            if (holders[i] == account) {
                holders[i] = holders[holders.length - 1];
                holders.pop();
                break;
            }
        }
    }
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return holders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    require(index > 0 && index <= holders.length, "Out of bounds");
    return holders[index - 1];
  }

  function recordDividend() external payable override {
    require(totalSupply > 0, "No supply");
    require(msg.value > 0, "No ETH");

    for (uint256 i = 0; i < holders.length; i++) {
        address holder = holders[i];
        uint256 share = balanceOf[holder].mul(msg.value).div(totalSupply);
        withdrawableDividend[holder] = withdrawableDividend[holder].add(share);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return withdrawableDividend[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = withdrawableDividend[msg.sender];
    require(amount > 0, "No dividend");

    withdrawableDividend[msg.sender] = 0;

    (bool success, ) = dest.call{value: amount}("");
    require(success, "Transfer failed");
  }
}