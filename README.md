# EduLoan - Mantle Co-Learning Camp Challenge

## Author
- Nama: Bagas Cahya Pamungkas
- GitHub: bagadevs
- Wallet: 0x168798D1Bb8FeC9A527D906f36e6b40e4Cfe7cc2

## Contract Address (Mantle Sepolia)
0x3FAcd254dDE3Ad5097ff16E6A632B5337f0dCBB5

## Features Implemented
- [x] Apply Loan
- [x] Approve/Reject Loan
- [x] Disburse Loan
- [x] Make Payment
- [x] Check Default

## Screenshots

### Deploy Contract
![Deploy](screenshots/deploy.png)

### Apply Loan
![Apply Loan](screenshots/apply-loan.png)
![Apply Loan Step 2](screenshots/apply-loan2.png)

### Approve Loan
![Approve Loan](screenshots/approve-loan.png)

### Payment
![Payment](screenshots/payment.png)


## How to Test
1. Deploy contract di Mantle Sepolia
2. Admin deposit funds
3. User apply loan
4. Admin approve loan
5. Admin disburse loan
6. User make payment

## Lessons Learned
- Memahami state machine pada smart contract  
- Cara menangani validasi status menggunakan modifier `inStatus`  
- Debug error revert seperti "Status pinjaman tidak valid"  
- Penggunaan event untuk tracking aktivitas kontrak  
- Test transaksi on-chain menggunakan Remix dan Mantle Explorer  
