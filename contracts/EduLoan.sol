// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/// @title EduLoan - Decentralized Student Loan System
/// @author Bagas Cahya Pamungkas
/// @notice Sistem pinjaman pendidikan terdesentralisasi di Mantle Network
/// @dev Challenge Final Mantle Co-Learning Camp

contract EduLoan {
    // ============================================
    // ENUMS & STRUCTS
    // ============================================

    enum LoanStatus {
        Pending,    
        Approved,   
        Active,     
        Repaid,     
        Defaulted   
    }

    struct Loan {
        uint256 loanId;
        address borrower;
        uint256 principalAmount;    
        uint256 interestRate;       
        uint256 totalAmount;      
        uint256 amountRepaid;      
        uint256 applicationTime;    
        uint256 approvalTime;     
        uint256 deadline;           
        LoanStatus status;
        string purpose;             
    }

    // ============================================
    // STATE VARIABLES
    // ============================================

    address public admin;
    uint256 public loanCounter;
    uint256 public constant INTEREST_RATE = 500; 
    uint256 public constant LOAN_DURATION = 365 days;
    uint256 public constant MIN_LOAN = 0.01 ether;
    uint256 public constant MAX_LOAN = 10 ether;

    mapping(uint256 => Loan) public loans;
    mapping(address => uint256[]) public borrowerLoans;

    // ============================================
    // EVENTS
    // ============================================

    event LoanApplied(uint256 indexed loanId, address indexed borrower, uint256 amount, string purpose);
    event LoanApproved(uint256 indexed loanId, address indexed borrower, uint256 totalAmount);
    event LoanRejected(uint256 indexed loanId, address indexed borrower, string reason);
    event LoanDisbursed(uint256 indexed loanId, address indexed borrower, uint256 amount);
    event PaymentMade(uint256 indexed loanId, address indexed borrower, uint256 amount, uint256 remaining);
    event LoanRepaid(uint256 indexed loanId, address indexed borrower);
    event LoanDefaulted(uint256 indexed loanId, address indexed borrower);
    event FundsDeposited(address indexed admin, uint256 amount);
    event FundsWithdrawn(address indexed admin, uint256 amount);

    // ============================================
    // MODIFIERS
    // ============================================

    modifier onlyAdmin() {
        require(msg.sender == admin, "Hanya admin yang dapat memanggil fungsi ini");
        _;
    }

    modifier onlyBorrower(uint256 _loanId) {
        require(loans[_loanId].borrower == msg.sender, "Hanya peminjam yang dapat memanggil fungsi ini");
        _;
    }

    modifier loanExists(uint256 _loanId) {
        require(_loanId > 0 && _loanId <= loanCounter, "Pinjaman tidak ditemukan");
        _;
    }

    modifier inStatus(uint256 _loanId, LoanStatus _status) {
        require(loans[_loanId].status == _status, "Status pinjaman tidak valid");
        _;
    }

    // ============================================
    // CONSTRUCTOR
    // ============================================

    constructor() {
        admin = msg.sender;
        loanCounter = 0;
    }

    // ============================================
    // MAIN FUNCTIONS
    // ============================================

    /// @notice Mahasiswa mengajukan pinjaman
    /// @param _amount Jumlah pinjaman yang diajukan
    /// @param _purpose Tujuan pinjaman
    function applyLoan(uint256 _amount, string memory _purpose) public {
        // Validasi amount
        require(_amount >= MIN_LOAN, "Jumlah pinjaman terlalu kecil");
        require(_amount <= MAX_LOAN, "Jumlah pinjaman terlalu besar");
        require(bytes(_purpose).length > 0, "Tujuan pinjaman tidak boleh kosong");

        // Increment loan counter
        loanCounter++;

        // Hitung total dengan bunga
        uint256 interest = calculateInterest(_amount);
        uint256 totalAmount = _amount + interest;

        // Buat Loan struct baru
        Loan memory newLoan = Loan({
            loanId: loanCounter,
            borrower: msg.sender,
            principalAmount: _amount,
            interestRate: INTEREST_RATE,
            totalAmount: totalAmount,
            amountRepaid: 0,
            applicationTime: block.timestamp,
            approvalTime: 0,
            deadline: 0,
            status: LoanStatus.Pending,
            purpose: _purpose
        });

        // Simpan di mapping
        loans[loanCounter] = newLoan;
        
        // Tambahkan loanId ke borrowerLoans
        borrowerLoans[msg.sender].push(loanCounter);

        // Emit event
        emit LoanApplied(loanCounter, msg.sender, _amount, _purpose);
    }

    /// @notice Admin menyetujui pinjaman
    /// @param _loanId ID pinjaman yang disetujui
    function approveLoan(uint256 _loanId) 
        public 
        onlyAdmin 
        loanExists(_loanId) 
        inStatus(_loanId, LoanStatus.Pending) 
    {
        Loan storage loan = loans[_loanId];
        
        loan.status = LoanStatus.Approved;
        loan.approvalTime = block.timestamp;

        emit LoanApproved(_loanId, loan.borrower, loan.totalAmount);
    }

    /// @notice Admin menolak pinjaman
    /// @param _loanId ID pinjaman yang ditolak
    /// @param _reason Alasan penolakan
    function rejectLoan(uint256 _loanId, string memory _reason) 
        public 
        onlyAdmin 
        loanExists(_loanId) 
        inStatus(_loanId, LoanStatus.Pending) 
    {
        Loan storage loan = loans[_loanId];
        
        // Hapus dari sistem (set ke Defaulted sebagai penanda ditolak)
        loan.status = LoanStatus.Defaulted;

        emit LoanRejected(_loanId, loan.borrower, _reason);
    }

    /// @notice Admin mencairkan dana pinjaman
    /// @param _loanId ID pinjaman yang dicairkan
    function disburseLoan(uint256 _loanId) 
        public 
        onlyAdmin 
        loanExists(_loanId) 
        inStatus(_loanId, LoanStatus.Approved) 
    {
        Loan storage loan = loans[_loanId];

        // Validasi contract balance cukup
        require(address(this).balance >= loan.principalAmount, "Saldo kontrak tidak mencukupi");

        // Transfer dana ke borrower
        (bool success, ) = payable(loan.borrower).call{value: loan.principalAmount}("");
        require(success, "Transfer gagal");

        // Set deadline
        loan.deadline = block.timestamp + LOAN_DURATION;

        // Update status ke Active
        loan.status = LoanStatus.Active;

        emit LoanDisbursed(_loanId, loan.borrower, loan.principalAmount);
    }

    /// @notice Borrower membayar cicilan
    /// @param _loanId ID pinjaman
    function makePayment(uint256 _loanId) 
        public 
        payable 
        loanExists(_loanId) 
        onlyBorrower(_loanId) 
        inStatus(_loanId, LoanStatus.Active) 
    {
        require(msg.value > 0, "Pembayaran harus lebih dari 0");

        Loan storage loan = loans[_loanId];

        // Validasi tidak overpay
        uint256 remaining = loan.totalAmount - loan.amountRepaid;
        require(msg.value <= remaining, "Pembayaran melebihi sisa hutang");

        // Update amountRepaid
        loan.amountRepaid += msg.value;

        // Hitung sisa pembayaran
        uint256 newRemaining = loan.totalAmount - loan.amountRepaid;

        // Jika lunas, update status ke Repaid
        if (loan.amountRepaid >= loan.totalAmount) {
            loan.status = LoanStatus.Repaid;
            emit LoanRepaid(_loanId, msg.sender);
        }

        emit PaymentMade(_loanId, msg.sender, msg.value, newRemaining);
    }

    /// @notice Cek apakah pinjaman sudah default
    /// @param _loanId ID pinjaman
    function checkDefault(uint256 _loanId) public loanExists(_loanId) {
        Loan storage loan = loans[_loanId];

        // Hanya cek jika status Active
        if (loan.status == LoanStatus.Active) {
            // Jika melewati deadline dan belum lunas
            if (block.timestamp > loan.deadline && loan.amountRepaid < loan.totalAmount) {
                loan.status = LoanStatus.Defaulted;
                emit LoanDefaulted(_loanId, loan.borrower);
            }
        }
    }

    // ============================================
    // VIEW FUNCTIONS
    // ============================================

    /// @notice Lihat detail pinjaman
    function getLoanDetails(uint256 _loanId) 
        public 
        view 
        loanExists(_loanId) 
        returns (Loan memory) 
    {
        return loans[_loanId];
    }

    /// @notice Lihat semua pinjaman milik caller
    function getMyLoans() public view returns (uint256[] memory) {
        return borrowerLoans[msg.sender];
    }

    /// @notice Hitung bunga dari principal
    function calculateInterest(uint256 _principal) public pure returns (uint256) {
        // Formula: (_principal * INTEREST_RATE) / 10000
        return (_principal * INTEREST_RATE) / 10000;
    }

    /// @notice Lihat sisa yang harus dibayar
    function getRemainingAmount(uint256 _loanId) 
        public 
        view 
        loanExists(_loanId) 
        returns (uint256) 
    {
        Loan memory loan = loans[_loanId];
        
        if (loan.amountRepaid >= loan.totalAmount) {
            return 0;
        }
        
        return loan.totalAmount - loan.amountRepaid;
    }

    /// @notice Lihat saldo contract
    function getContractBalance() public view returns (uint256) {
        return address(this).balance;
    }

    // ============================================
    // ADMIN FUNCTIONS
    // ============================================

    /// @notice Admin deposit dana ke contract
    function depositFunds() public payable onlyAdmin {
        require(msg.value > 0, "Deposit amount must be greater than 0");
        emit FundsDeposited(msg.sender, msg.value);
    }

    /// @notice Admin withdraw dana dari contract
    function withdrawFunds(uint256 _amount) public onlyAdmin {
        require(_amount > 0, "Withdrawal amount must be greater than 0");
        require(address(this).balance >= _amount, "Insufficient contract balance");

        (bool success, ) = payable(admin).call{value: _amount}("");
        require(success, "Withdrawal failed");

        emit FundsWithdrawn(msg.sender, _amount);
    }

    // ============================================
    // FALLBACK & RECEIVE
    // ============================================

    /// @notice Receive function untuk menerima ETH langsung
    receive() external payable {
        emit FundsDeposited(msg.sender, msg.value);
    }

    /// @notice Fallback function
    fallback() external payable {
        emit FundsDeposited(msg.sender, msg.value);
    }
}