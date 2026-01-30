# ChainFund Smart Contracts

Platform crowdfunding non-custodial berbasis blockchain menggunakan **Foundry/Forge** untuk Base Network.

## 📁 Project Structure

```
contracts/
├── src/
│   ├── CampaignFactory.sol    # Factory untuk membuat campaign
│   └── CampaignVault.sol      # Vault untuk menyimpan dana IDRX
├── script/
│   └── Deploy.s.sol           # Script deployment
├── test/
│   └── Campaign.t.sol         # Unit tests
├── lib/
│   ├── forge-std/             # Foundry testing library
│   └── openzeppelin-contracts/ # OpenZeppelin contracts
├── foundry.toml               # Foundry configuration
└── .env.example               # Environment variables template
```

## 🛠️ Prerequisites

### Install Foundry (Windows)

**Option 1: Using foundryup (recommended)**

```bash
# In Git Bash or WSL
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

**Option 2: Using Cargo**

```bash
cargo install --git https://github.com/foundry-rs/foundry --profile release forge cast chisel anvil
```

**Option 3: Download prebuilt binaries**
Download from: https://github.com/foundry-rs/foundry/releases

## 🚀 Getting Started

### 1. Setup Environment

```bash
cd contracts
cp .env.example .env
# Edit .env with your values
```

### 2. Build Contracts

```bash
forge build
```

### 3. Run Tests

```bash
forge test -vvv
```

### 4. Deploy to Base Sepolia

```bash
# Load environment variables
source .env

# Deploy
forge script script/Deploy.s.sol --rpc-url $BASE_SEPOLIA_RPC_URL --broadcast --verify
```

## 📜 Smart Contracts

### CampaignFactory

Factory contract untuk membuat campaign baru.

**Functions:**

- `createCampaign(uint256 target, uint256 duration)` - Buat campaign baru
- `getCampaigns()` - Daftar semua campaign
- `getCampaignsByOwner(address)` - Campaign per owner

### CampaignVault

Vault untuk menyimpan dana IDRX campaign.

**Functions:**

- `invest(uint256 amount)` - Investasi IDRX (investor)
- `withdrawByOwner()` - Withdraw dana jika sukses (UMKM)
- `claimRefund()` - Refund jika gagal (investor)

**View Functions:**

- `isActive()` - Cek apakah campaign masih aktif
- `isSuccessful()` - Cek apakah target tercapai
- `getProgress()` - Progress dalam basis points
- `getCampaignInfo()` - Info lengkap campaign

## 🔒 Security Principles

- ✅ Semua validasi dilakukan di smart contract
- ✅ Identitas user = `msg.sender`
- ✅ Dana hanya mengalir: Wallet → Contract → Wallet
- ❌ Tidak ada admin override
- ❌ Tidak ada custodial wallet

## 🌐 Network Configuration

| Network      | RPC URL                  | Chain ID |
| ------------ | ------------------------ | -------- |
| Base Sepolia | https://sepolia.base.org | 84532    |
| Base Mainnet | https://mainnet.base.org | 8453     |

## 📝 License

MIT
