# Business Model IP Registry

A decentralized smart contract system for registering and protecting innovative business models and process patents on the Stacks blockchain. This contract provides a transparent, immutable registry for intellectual property rights management with built-in ownership transfer and expiration tracking capabilities.

## Overview

The Business Model IP Registry enables individuals and organizations to register their innovative business models and processes as digital patents on the blockchain. Each registration is cryptographically secured with a unique hash, preventing duplicate registrations while maintaining transparency and verifiability.

## Features

- **Patent Registration**: Register business models and process patents with unique identifiers
- **Duplicate Prevention**: Hash-based verification prevents duplicate patent registrations
- **Ownership Management**: Transfer patent ownership between principals with complete audit trail
- **Expiration Tracking**: Configurable validity periods (1-20 years) with automatic expiration detection
- **Patent Renewal**: Extend patent validity by additional years
- **Revocation Support**: Patent owners can voluntarily revoke their patents
- **Transfer History**: Complete historical record of all ownership transfers
- **Owner Portfolio Tracking**: Query all patents owned by a specific address
- **Status Management**: Track patent status (active, revoked, expired)
- **Validation Checks**: Built-in functions to verify patent validity and expiration status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Data Structures

#### Business Model Registry
Stores core patent information:
- Owner principal
- Title (up to 256 ASCII characters)
- Description (up to 1024 UTF-8 characters)
- Patent hash (32-byte buffer)
- Registration date (block height)
- Expiration date (block height)
- Status (active/revoked)

#### Supporting Maps
- **owner-patents**: Index of patents by owner
- **owner-patent-count**: Count of patents per owner
- **patent-hash-registry**: Reverse lookup from hash to patent ID
- **transfer-history**: Complete transfer audit trail
- **transfer-count**: Number of transfers per patent

### Constants

- **err-owner-only** (u100): Restricted to contract owner
- **err-not-found** (u101): Patent not found
- **err-already-registered** (u102): Patent hash already exists
- **err-unauthorized** (u103): Caller not authorized
- **err-invalid-input** (u104): Invalid input parameters
- **err-expired** (u105): Patent has expired

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0 or higher
- [Node.js](https://nodejs.org/) v14 or higher (for development tools)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd business-model
```

2. Navigate to the contract directory:
```bash
cd business-model_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering a Patent

```clarity
;; Register a new business model patent with 5-year validity
(contract-call? .business-model register-patent
  "Decentralized Marketplace Model"
  u"A novel approach to peer-to-peer marketplace transactions using blockchain technology"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  u5
)
;; Returns: (ok u1) - Patent ID
```

### Transferring Patent Ownership

```clarity
;; Transfer patent #1 to a new owner
(contract-call? .business-model transfer-patent
  u1
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
;; Returns: (ok true)
```

### Renewing a Patent

```clarity
;; Extend patent #1 by 3 additional years
(contract-call? .business-model renew-patent
  u1
  u3
)
;; Returns: (ok <new-expiration-height>)
```

### Revoking a Patent

```clarity
;; Revoke patent #1 (owner only)
(contract-call? .business-model revoke-patent u1)
;; Returns: (ok true)
```

### Querying Patent Information

```clarity
;; Get patent details
(contract-call? .business-model get-patent u1)

;; Check if patent is valid and active
(contract-call? .business-model is-patent-valid u1)

;; Check if patent is expired
(contract-call? .business-model is-patent-expired u1)

;; Get total registered patents
(contract-call? .business-model get-total-patents)
```

### Checking Patent Ownership

```clarity
;; Get number of patents owned by an address
(contract-call? .business-model get-owner-patent-count
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)

;; Get specific patent by owner and index
(contract-call? .business-model get-owner-patent-by-index
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u0
)
```

### Verifying Patent Hash

```clarity
;; Check if a patent hash is already registered
(contract-call? .business-model is-patent-registered
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)

;; Get patent ID by hash
(contract-call? .business-model get-patent-id-by-hash
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Transfer History

```clarity
;; Get number of transfers for patent #1
(contract-call? .business-model get-transfer-count u1)

;; Get specific transfer record
(contract-call? .business-model get-transfer-history u1 u0)
```

## Contract Functions Documentation

### Public Functions

#### register-patent
Registers a new business model patent.

**Parameters:**
- `title` (string-ascii 256): Patent title
- `description` (string-utf8 1024): Detailed description
- `patent-hash` (buff 32): Unique cryptographic hash of the patent
- `validity-years` (uint): Validity period in years (1-20)

**Returns:** `(ok uint)` - The new patent ID

**Validations:**
- Title must not be empty
- Description must not be empty
- Validity years must be between 1 and 20
- Patent hash must not already exist in the registry

**Notes:**
- Validity period is calculated as years × 52,560 blocks (approximate blocks per year)
- Patent status is set to "active" upon registration
- Automatically tracks the patent for the owner

---

#### transfer-patent
Transfers patent ownership to a new principal.

**Parameters:**
- `patent-id` (uint): ID of the patent to transfer
- `new-owner` (principal): Address of the new owner

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the current patent owner
- Patent must have "active" status
- Patent must not be expired

**Effects:**
- Updates patent owner
- Records transfer in history
- Updates owner patent counts
- Increments transfer counter

---

#### revoke-patent
Revokes a patent, changing its status to "revoked".

**Parameters:**
- `patent-id` (uint): ID of the patent to revoke

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the patent owner

**Notes:**
- Revocation is permanent and cannot be undone
- Revoked patents cannot be transferred

---

#### renew-patent
Extends the expiration date of a patent.

**Parameters:**
- `patent-id` (uint): ID of the patent to renew
- `additional-years` (uint): Number of years to extend (1-20)

**Returns:** `(ok uint)` - The new expiration block height

**Validations:**
- Caller must be the patent owner
- Patent must have "active" status
- Additional years must be between 1 and 20

**Notes:**
- Renewal can be performed even after expiration
- New expiration is calculated from current expiration, not current block height

---

### Read-Only Functions

#### get-patent
Retrieves complete patent information.

**Parameters:**
- `patent-id` (uint): Patent ID to query

**Returns:** `(ok (optional {...}))` - Patent data or none if not found

---

#### get-total-patents
Returns the total number of registered patents.

**Returns:** `(ok uint)` - Total patent count

---

#### is-patent-registered
Checks if a patent hash is already registered.

**Parameters:**
- `patent-hash` (buff 32): Hash to check

**Returns:** `(ok bool)` - true if registered, false otherwise

---

#### get-patent-id-by-hash
Retrieves patent ID associated with a hash.

**Parameters:**
- `patent-hash` (buff 32): Patent hash to lookup

**Returns:** `(ok (optional {patent-id: uint}))` - Patent ID or none

---

#### get-owner-patent-count
Gets the number of patents owned by an address.

**Parameters:**
- `owner` (principal): Address to query

**Returns:** `(ok {count: uint})` - Patent count

---

#### get-owner-patent-by-index
Retrieves a specific patent owned by an address.

**Parameters:**
- `owner` (principal): Owner address
- `index` (uint): Index in owner's patent list

**Returns:** `(ok (optional {patent-id: uint}))` - Patent ID or none

---

#### get-transfer-history
Retrieves transfer record for a patent.

**Parameters:**
- `patent-id` (uint): Patent ID
- `transfer-index` (uint): Transfer index

**Returns:** `(ok (optional {...}))` - Transfer details or none

---

#### get-transfer-count
Gets the total number of transfers for a patent.

**Parameters:**
- `patent-id` (uint): Patent ID

**Returns:** `(ok {count: uint})` - Transfer count

---

#### is-patent-expired
Checks if a patent has expired.

**Parameters:**
- `patent-id` (uint): Patent ID

**Returns:** `(ok bool)` - true if expired, false otherwise

---

#### is-patent-valid
Checks if a patent is both active and not expired.

**Parameters:**
- `patent-id` (uint): Patent ID

**Returns:** `(ok bool)` - true if valid, false otherwise

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet integrate
```

3. Follow the prompts to deploy to testnet

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX in your deployment wallet

3. Deploy the contract:
```bash
clarinet deploy --mainnet
```

4. Verify the deployment on a Stacks explorer

### Post-Deployment Verification

After deployment, verify the contract:

```bash
# Check contract is deployed
clarinet contracts

# Run integration tests
clarinet test --integration
```

## Security Notes

### Best Practices

1. **Hash Generation**: Generate patent hashes off-chain using a cryptographically secure hash function (SHA-256 recommended). Never expose the underlying patent details in the hash.

2. **Ownership Verification**: Always verify patent ownership before attempting transfers or modifications. The contract enforces ownership checks, but applications should implement UI-level verification.

3. **Expiration Monitoring**: Implement monitoring systems to track patent expiration dates. While the contract prevents expired patent transfers, owners should be notified before expiration.

4. **Input Validation**: Although the contract validates inputs, applications should perform client-side validation to improve user experience and reduce failed transactions.

5. **Patent Hash Uniqueness**: Ensure patent hashes are truly unique. Consider including timestamps or nonces in the hash input to prevent collisions.

### Security Considerations

- **Immutability**: Once registered, patent data cannot be modified (only status and expiration can change). Ensure all information is correct before registration.

- **No Access Control Lists**: The contract does not implement role-based access control. Only patent owners can modify their patents.

- **Transfer Irrevocability**: Patent transfers are immediate and cannot be reversed. Implement confirmation mechanisms in user interfaces.

- **Block Height Timing**: Expiration is based on block height, not wall-clock time. Approximately 52,560 blocks per year, but actual time may vary.

- **Gas Costs**: Complex operations like registration and transfer consume gas. Ensure sufficient STX balance for transaction fees.

### Audit Recommendations

Before mainnet deployment, consider:

- Third-party security audit of the smart contract
- Comprehensive test coverage including edge cases
- Stress testing with high transaction volumes
- Review of economic incentives and attack vectors
- Documentation review for completeness and accuracy

### Known Limitations

1. **No Patent Updates**: Patent details (title, description, hash) cannot be updated after registration. Consider careful review before submission.

2. **Owner Count Tracking**: The owner-patent-count may not accurately reflect current ownership after transfers, as it tracks total assignments rather than current holdings.

3. **Block Time Variance**: Expiration calculations assume consistent block times, which may vary on the Stacks network.

4. **No Payment Integration**: The contract does not include payment mechanisms for registration or renewal fees. These can be added via wrapper contracts if needed.

## License

This project is provided as-is for educational and commercial use. Review applicable intellectual property laws in your jurisdiction before deploying.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs, features, or documentation improvements.

## Support

For questions or support, please open an issue in the repository.
