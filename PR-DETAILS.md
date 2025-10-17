# Blockchain IP Registry Smart Contracts

This PR implements the core smart contracts for the blockchain intellectual property registry system.

## Features Implemented

### Creation Timestamp Ledger (`creation-timestamp-ledger.clar`)

- Registration of creative works with cryptographic hashes
- Secure timestamping of registrations using blockchain height
- Metadata storage for works including keywords and collaborators
- Certificate generation for authenticity verification
- Public and private registration modes
- Bulk registration capability for multiple works

### Automated Licensing System (`automated-licensing-system.clar`)

- Ownership registration and verification
- License offer creation with customizable terms
- License acceptance by interested licensees
- Support for different license types (exclusive/non-exclusive)
- Commercial and derivative work permissions
- Royalty tracking and payment reporting
- License revocation capabilities

## Technical Details

- The contracts use Clarity's map data structures to efficiently store registration and licensing data
- Rigorous input validation for all data entry points
- Permission checks to ensure only owners can modify their works
- Read-only functions to query work details and license status

## Testing

Both contracts pass `clarinet check` validation with no errors.

## Next Steps

- Add comprehensive unit tests
- Integrate with a frontend application
- Develop additional features like dispute resolution and rights transfer