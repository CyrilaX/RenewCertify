# Renew Certify v1 - NFT-Based Refurbishment Certificates

A Clarity smart contract that enables certified refurbishers to issue NFT-based certificates for repaired and refurbished goods, building trust and transparency in the secondary market.

## Overview

The Renew Certify system provides a blockchain-based solution for tracking and verifying refurbished products. Each refurbished item receives a unique NFT certificate that contains important information about the refurbishment process, creating an immutable record of the product's repair history.

## Features

- **Certified Refurbisher Whitelist**: Only approved refurbishers can issue certificates
- **NFT-Based Certificates**: Each refurbished product gets a unique, transferable certificate
- **Immutable Records**: Product serial numbers, refurbishment dates, and metadata stored on-chain
- **Transfer Support**: Certificates can be transferred when products are resold
- **SIP-009 Compatible**: Implements core NFT standard functions for interoperability

## Contract Architecture

### Data Structures

#### NFT Token
```clarity
renew-certificate (non-fungible-token)
```
Unique identifier for each refurbishment certificate.

#### Certificate Data
```clarity
{
    product-serial: (string-ascii 64),
    refurbisher: principal,
    refurbish-date-iso: (string-ascii 10),
    metadata-url: (string-ascii 256)
}
```

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `CONTRACT-OWNER` | tx-sender | Contract deployer address |
| `ERR-NOT-AUTHORIZED` | u100 | Caller lacks permission |
| `ERR-REFURBISHER-NOT-CERTIFIED` | u101 | Refurbisher not whitelisted |
| `ERR-REFURBISHER-ALREADY-CERTIFIED` | u102 | Refurbisher already exists |
| `ERR-CERTIFICATE-NOT-FOUND` | u103 | Certificate doesn't exist |
| `ERR-SENDER-IS-NOT-OWNER` | u104 | Sender is not token owner |
| `ERR-INVALID-TOKEN-ID` | u105 | Invalid token ID provided |

## Functions

### Admin Functions

#### `add-certified-refurbisher`
Adds a principal to the certified refurbisher whitelist.

```clarity
(add-certified-refurbisher (who principal))
```

**Parameters:**
- `who`: Principal address to certify

**Access:** Contract owner only

**Returns:** `(ok true)` on success

---

#### `remove-certified-refurbisher`
Removes a principal from the certified refurbisher whitelist.

```clarity
(remove-certified-refurbisher (who principal))
```

**Parameters:**
- `who`: Principal address to remove

**Access:** Contract owner only

**Returns:** `(ok true)` on success

---

### Core Public Functions

#### `issue-certificate`
Issues a new refurbishment certificate NFT for a product.

```clarity
(issue-certificate 
    (owner principal) 
    (product-serial (string-ascii 64)) 
    (refurbish-date-iso (string-ascii 10)) 
    (metadata-url (string-ascii 256)))
```

**Parameters:**
- `owner`: Principal who will own the certificate
- `product-serial`: Unique product serial number (max 64 chars)
- `refurbish-date-iso`: Refurbishment date in ISO format "YYYY-MM-DD"
- `metadata-url`: URL to detailed refurbishment information (max 256 chars)

**Access:** Certified refurbishers only

**Returns:** `(ok token-id)` - The newly minted certificate ID

**Events:**
```clarity
{
    type: "certificate_issued",
    certificate-id: uint,
    product-serial: string,
    owner: principal,
    refurbisher: principal
}
```

---

#### `transfer`
Transfers a certificate to a new owner (e.g., when selling the refurbished product).

```clarity
(transfer (token-id uint) (sender principal) (recipient principal))
```

**Parameters:**
- `token-id`: Certificate ID to transfer
- `sender`: Current owner (must match tx-sender)
- `recipient`: New owner address

**Access:** Current token owner only

**Returns:** `(ok true)` on success

**Events:**
```clarity
{
    type: "certificate_transfer",
    certificate-id: uint,
    from: principal,
    to: principal
}
```

---

### Read-Only Functions

#### `get-last-token-id`
Returns the most recently issued token ID.

```clarity
(get-last-token-id)
```

**Returns:** `(ok uint)` - Last token ID

---

#### `get-token-uri`
Returns the metadata URL for a certificate.

```clarity
(get-token-uri (token-id uint))
```

**Returns:** `(ok (some string))` or `(ok none)` if not found

---

#### `get-owner`
Returns the current owner of a certificate.

```clarity
(get-owner (token-id uint))
```

**Returns:** `(ok (some principal))` or `(ok none)` if not found

---

#### `get-certificate-details`
Returns complete certificate information.

```clarity
(get-certificate-details (token-id uint))
```

**Returns:** Certificate data tuple or `none`

---

#### `is-certified`
Checks if a principal is a certified refurbisher.

```clarity
(is-certified (who principal))
```

**Returns:** `bool` - true if certified, false otherwise

---

#### `get-certificate-refurbisher`
Returns the refurbisher who issued a certificate.

```clarity
(get-certificate-refurbisher (token-id uint))
```

**Returns:** `(some principal)` or `none`

---

#### `get-certificate-serial`
Returns the product serial number for a certificate.

```clarity
(get-certificate-serial (token-id uint))
```

**Returns:** `(some string)` or `none`

---

## Usage Examples

### 1. Setting Up a Certified Refurbisher

```clarity
;; As contract owner
(contract-call? .renew-certify-v1 add-certified-refurbisher 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### 2. Issuing a Certificate

```clarity
;; As certified refurbisher
(contract-call? .renew-certify-v1 issue-certificate
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; owner
    "SN-12345-ABCDE"                              ;; product-serial
    "2025-10-20"                                  ;; refurbish-date
    "https://example.com/cert/12345"              ;; metadata-url
)
;; Returns: (ok u1)
```

### 3. Transferring a Certificate

```clarity
;; As current owner
(contract-call? .renew-certify-v1 transfer
    u1                                             ;; token-id
    tx-sender                                      ;; sender (current owner)
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; recipient
)
```

### 4. Checking Certificate Details

```clarity
;; Anyone can read
(contract-call? .renew-certify-v1 get-certificate-details u1)
;; Returns:
;; (some {
;;     product-serial: "SN-12345-ABCDE",
;;     refurbisher: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7,
;;     refurbish-date-iso: "2025-10-20",
;;     metadata-url: "https://example.com/cert/12345"
;; })
```

## Testing

### Prerequisites
- Clarinet 0.31.1 or higher
- Clarity language support

### Running Tests

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Start local console
clarinet console
```

## Security Considerations

1. **Centralized Control**: The contract owner has exclusive rights to add/remove certified refurbishers
2. **Immutable Data**: Once issued, certificate data cannot be modified (only ownership can transfer)
3. **No Burning Mechanism**: Certificates cannot be destroyed once issued
4. **Serial Number Uniqueness**: The contract does not enforce unique serial numbers - this should be handled at the application layer

## Use Cases

- **Consumer Electronics**: Refurbished phones, laptops, tablets
- **Home Appliances**: Repaired washers, refrigerators, microwaves
- **Automotive Parts**: Refurbished engine components, transmissions
- **Industrial Equipment**: Reconditioned machinery and tools
- **Medical Devices**: Certified refurbished medical equipment

## Future Enhancements

- Multi-signature approval for adding refurbishers
- Certificate revocation mechanism
- Serial number uniqueness enforcement
- Batch certificate issuance
- Integration with decentralized storage (IPFS)
- Warranty period tracking
- Parts replacement history

## License

This contract is provided as-is for educational and commercial use.

## Contributing

Contributions are welcome! Please ensure all changes:
- Pass `clarinet check` without errors
- Include appropriate test coverage
- Follow Clarity best practices
- Maintain backward compatibility

## Contact

For questions or support, please open an issue in the repository.

---

**Version:** 1.0.0  
**Clarity Version:** Compatible with Clarinet 0.31.1+  
**Last Updated:** October 2025