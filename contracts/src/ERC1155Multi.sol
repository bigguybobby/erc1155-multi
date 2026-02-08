// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ERC1155Multi — Multi-token with batch ops, burn, and per-token URI
contract ERC1155Multi {
    address public owner;
    string public name;
    string public symbol;

    mapping(uint256 => mapping(address => uint256)) public balanceOf;
    mapping(address => mapping(address => bool)) public isApprovedForAll;
    mapping(uint256 => string) private _uris;
    mapping(uint256 => uint256) public totalSupply;
    uint256 public nextId;

    event TransferSingle(address indexed operator, address indexed from, address indexed to, uint256 id, uint256 value);
    event TransferBatch(address indexed operator, address indexed from, address indexed to, uint256[] ids, uint256[] values);
    event ApprovalForAll(address indexed account, address indexed operator, bool approved);
    event URI(string value, uint256 indexed id);

    modifier onlyOwner() { require(msg.sender == owner, "not owner"); _; }

    constructor(string memory _name, string memory _symbol) {
        name = _name;
        symbol = _symbol;
        owner = msg.sender;
    }

    function mint(address _to, uint256 _id, uint256 _amount) external onlyOwner {
        require(_to != address(0), "zero address");
        require(_amount > 0, "zero amount");
        balanceOf[_id][_to] += _amount;
        totalSupply[_id] += _amount;
        emit TransferSingle(msg.sender, address(0), _to, _id, _amount);
    }

    function mintBatch(address _to, uint256[] calldata _ids, uint256[] calldata _amounts) external onlyOwner {
        require(_to != address(0), "zero address");
        require(_ids.length == _amounts.length, "length mismatch");
        require(_ids.length > 0, "empty");
        for (uint256 i; i < _ids.length; i++) {
            require(_amounts[i] > 0, "zero amount");
            balanceOf[_ids[i]][_to] += _amounts[i];
            totalSupply[_ids[i]] += _amounts[i];
        }
        emit TransferBatch(msg.sender, address(0), _to, _ids, _amounts);
    }

    function burn(address _from, uint256 _id, uint256 _amount) external {
        require(_from == msg.sender || isApprovedForAll[_from][msg.sender], "not authorized");
        require(balanceOf[_id][_from] >= _amount, "insufficient");
        require(_amount > 0, "zero amount");
        balanceOf[_id][_from] -= _amount;
        totalSupply[_id] -= _amount;
        emit TransferSingle(msg.sender, _from, address(0), _id, _amount);
    }

    function safeTransferFrom(address _from, address _to, uint256 _id, uint256 _amount, bytes calldata) external {
        require(_from == msg.sender || isApprovedForAll[_from][msg.sender], "not authorized");
        require(_to != address(0), "zero address");
        require(balanceOf[_id][_from] >= _amount, "insufficient");
        require(_amount > 0, "zero amount");
        balanceOf[_id][_from] -= _amount;
        balanceOf[_id][_to] += _amount;
        emit TransferSingle(msg.sender, _from, _to, _id, _amount);
    }

    function safeBatchTransferFrom(address _from, address _to, uint256[] calldata _ids, uint256[] calldata _amounts, bytes calldata) external {
        require(_from == msg.sender || isApprovedForAll[_from][msg.sender], "not authorized");
        require(_to != address(0), "zero address");
        require(_ids.length == _amounts.length, "length mismatch");
        for (uint256 i; i < _ids.length; i++) {
            require(balanceOf[_ids[i]][_from] >= _amounts[i], "insufficient");
            balanceOf[_ids[i]][_from] -= _amounts[i];
            balanceOf[_ids[i]][_to] += _amounts[i];
        }
        emit TransferBatch(msg.sender, _from, _to, _ids, _amounts);
    }

    function setApprovalForAll(address _operator, bool _approved) external {
        isApprovedForAll[msg.sender][_operator] = _approved;
        emit ApprovalForAll(msg.sender, _operator, _approved);
    }

    function setURI(uint256 _id, string calldata _uri) external onlyOwner {
        _uris[_id] = _uri;
        emit URI(_uri, _id);
    }

    function uri(uint256 _id) external view returns (string memory) {
        return _uris[_id];
    }

    function balanceOfBatch(address[] calldata _owners, uint256[] calldata _ids) external view returns (uint256[] memory bals) {
        require(_owners.length == _ids.length, "length mismatch");
        bals = new uint256[](_owners.length);
        for (uint256 i; i < _owners.length; i++) {
            bals[i] = balanceOf[_ids[i]][_owners[i]];
        }
    }

    function supportsInterface(bytes4 id) external pure returns (bool) {
        return id == 0xd9b67a26 || id == 0x01ffc9a7; // ERC1155, ERC165
    }

    function create(string calldata _uri, uint256 _initialSupply, address _to) external onlyOwner returns (uint256 id) {
        id = nextId++;
        if (bytes(_uri).length > 0) { _uris[id] = _uri; emit URI(_uri, id); }
        if (_initialSupply > 0) {
            require(_to != address(0), "zero address");
            balanceOf[id][_to] += _initialSupply;
            totalSupply[id] += _initialSupply;
            emit TransferSingle(msg.sender, address(0), _to, id, _initialSupply);
        }
    }
}
