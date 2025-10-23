STACK-names

A decentralized ENS-style name registry for the Stacks blockchain, written in Clarity.  
Inspired by the Ethereum Name Service (ENS), this contract allows users to register, renew, update, and transfer human-readable names on Stacks.

---

Features

- **Register** a unique name for a fee (default: 1 STX/year)
- **Renew** your name to extend its expiration
- **Update** metadata (e.g., IPFS hash, JSON link) associated with your name
- **Transfer** ownership of a name to another principal
- **Reverse lookup**: find a name by owner
- **Expiration**: names expire if not renewed

---

 Contract Overview

- **Registration Fee:** 1 STX (1,000,000 microSTX)
- **Registration Duration:** 1 year (approx. 52,560 blocks)
- **Name Length:** Up to 48 UTF-8 characters
- **Metadata:** Up to 256 UTF-8 characters

---

Public Functions

- `register (name)`  
  Register a new name if available.

- `renew (name)`  
  Renew an existing name for another year.

- `update-data (name, data)`  
  Update the metadata for a name.

- `transfer (name, new-owner)`  
  Transfer ownership of a name to another principal.

---

 Read-Only Functions

- `get-name (name)`  
  Get all info for a name.

- `get-owner (name)`  
  Get the owner principal for a name.

- `get-name-by-owner (who)`  
  Reverse lookup: get the name owned by a principal.

- `is-name-expired (name)`  
  Check if a name is expired.

---

 Error Codes

| Code | Meaning                |
|------|------------------------|
| 100  | Name already taken     |
| 101  | Not the owner          |
| 102  | Name not found         |
| 103  | Name expired           |
| 104  | Fee error              |
| 105  | Invalid name           |
| 106  | Invalid data           |

---

 Usage

Deploy with [Clarinet](https://docs.stacks.co/write-smart-contracts/clarinet) or the Stacks CLI.

Example registration:
```clarity
(register "myname.stx")
