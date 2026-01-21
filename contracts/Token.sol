pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
    using SafeMath for uint256;

    // ------------------------------------------
    // DO NOT EDIT (given section)
    // ------------------------------------------
    uint256 public totalSupply;
    uint256 public decimals = 18;
    string public name = "Test token";
    string public symbol = "TEST";
    mapping(address => uint256) public balanceOf;

    // IERC20
    mapping(address => mapping(address => uint256)) private allowances;

    function allowance(address owner, address spender) external view override returns (uint256) {
        return allowances[owner][spender];
    }

    function approve(address spender, uint256 value) external override returns (bool) {
        allowances[msg.sender][spender] = value;
        return true;
    }

    function transfer(address to, uint256 value) external override returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external override returns (bool) {
        allowances[from][msg.sender] =
            allowances[from][msg.sender].sub(value);

        _transfer(from, to, value);
        return true;
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(to != address(0), "invalid recipient");

        balanceOf[from] = balanceOf[from].sub(value);
        balanceOf[to] = balanceOf[to].add(value);

        _updateHolder(from);
        _updateHolder(to);
    }

    // IMintableToken
    function mint() external payable override {
        require(msg.value > 0, "no eth");

        balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
        totalSupply = totalSupply.add(msg.value);

        _updateHolder(msg.sender);
    }

    function burn(address payable dest) external override {
        uint256 amount = balanceOf[msg.sender];
        require(amount > 0, "no tokens");

        balanceOf[msg.sender] = 0;
        totalSupply = totalSupply.sub(amount);

        dest.transfer(amount);
        _updateHolder(msg.sender);
    }

    address[] private holders;
    mapping(address => bool) private isHolder;
    mapping(address => uint256) private holderIndex;

    function _addHolder(address user) internal {
        if (!isHolder[user]) {
            isHolder[user] = true;
            holderIndex[user] = holders.length;
            holders.push(user);
        }
    }

    function _removeHolder(address user) internal {
        if (!isHolder[user]) return;

        uint256 index = holderIndex[user];
        uint256 lastIndex = holders.length - 1;

        if (index != lastIndex) {
            address lastHolder = holders[lastIndex];
            holders[index] = lastHolder;
            holderIndex[lastHolder] = index;
        }

        holders.pop();
        delete holderIndex[user];
        isHolder[user] = false;
    }

    function _updateHolder(address user) internal {
        if (balanceOf[user] > 0) {
            _addHolder(user);
        } else {
            _removeHolder(user);
        }
    }

    function getNumTokenHolders() external view override returns (uint256) {
        return holders.length;
    }

    function getTokenHolder(uint256 index) external view override returns (address) {
        if (index == 0 || index > holders.length) {
            return address(0);
        }
        return holders[index - 1];
    }

    // IDividends
    mapping(address => uint256) private withdrawableDividend;

    function recordDividend() external payable override {
        require(msg.value > 0, "empty dividend");
        require(totalSupply > 0, "no supply");

        uint256 dividend = msg.value;

        for (uint256 i = 0; i < holders.length; i++) {
            address holder = holders[i];
            uint256 bal = balanceOf[holder];

            if (bal > 0) {
                uint256 share = dividend.mul(bal).div(totalSupply);

                withdrawableDividend[holder] =
                    withdrawableDividend[holder].add(share);
            }
        }
    }

    function getWithdrawableDividend(address payee) external view override returns (uint256) {
        return withdrawableDividend[payee];
    }

    function withdrawDividend(address payable dest) external override {
        uint256 amount = withdrawableDividend[msg.sender];
        require(amount > 0, "nothing to withdraw");

        withdrawableDividend[msg.sender] = 0;
        dest.transfer(amount);
    }
}
