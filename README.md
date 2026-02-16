# ExaminerScore

A comprehensive smart contract for tracking and managing security examiner reputations on the Stacks blockchain. This contract provides a transparent, decentralized system for monitoring audit completion rates, vulnerability finding accuracy, and client feedback with multi-signature credibility verification.

## Overview

ExaminerScore enables security auditors to build verifiable reputations based on their performance metrics. The contract tracks key performance indicators including audit completion rates, vulnerability detection accuracy, and client satisfaction scores. It implements a multi-signature verification system to ensure credibility and authenticity of examiner credentials.

## Features

- **Examiner Registration**: Self-service registration system for security auditors
- **Audit Tracking**: Complete lifecycle management of security audits from creation to completion
- **Performance Metrics**: Automated tracking of completion rates, vulnerability accuracy, and feedback scores
- **Client Feedback System**: Structured feedback mechanism with 100-point scoring scale
- **Multi-Signature Verification**: Credibility verification requiring multiple authorized signatures
- **Reputation Scoring**: Composite reputation score calculated from weighted performance metrics
- **Access Control**: Owner-controlled authorization system for verifiers and examiner management
- **Transparency**: All metrics and scores are publicly readable on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Constants

- **Minimum Required Signatures**: 3 signatures required for verification approval
- **Feedback Score Range**: 0-100 points
- **Reputation Score Weights**:
  - Completion Rate: 30%
  - Accuracy Rate: 40%
  - Feedback Score: 30%

### Data Structures

#### Examiner Profile
- Unique examiner ID
- Total audits assigned
- Completed audits count
- Total vulnerabilities found
- Accurate vulnerabilities confirmed
- Cumulative feedback score
- Feedback count
- Active status
- Registration block height

#### Audit Records
- Audit ID
- Examiner principal
- Project name
- Vulnerabilities found and confirmed
- Completion status
- Client principal
- Creation and completion block heights

#### Verification Requests
- Verification ID
- Examiner principal
- Verification type and description
- Required and current signature counts
- Approval status
- Creation block height

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for development dependencies)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ExaminerScore
```

2. Navigate to the contract directory:
```bash
cd ExaminerScore_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as an Examiner

```clarity
(contract-call? .ExaminerScore register-examiner)
```

Returns: `(ok examiner-id)`

### Create an Audit

```clarity
(contract-call? .ExaminerScore create-audit
  "MyDeFi Protocol v2.0"
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns: `(ok audit-id)`

### Complete an Audit

```clarity
(contract-call? .ExaminerScore complete-audit
  u1         ;; audit-id
  u5         ;; vulnerabilities-found
  u4)        ;; vulnerabilities-confirmed
```

Returns: `(ok true)`

### Submit Client Feedback

```clarity
(contract-call? .ExaminerScore submit-feedback
  u1         ;; audit-id
  u85        ;; score (0-100)
  u"Excellent work, thorough analysis and clear communication")
```

Returns: `(ok true)`

### Create Verification Request

```clarity
(contract-call? .ExaminerScore create-verification-request
  "certification"
  u"OSCP certified security professional with 5 years experience")
```

Returns: `(ok verification-id)`

### Query Examiner Reputation

```clarity
;; Get examiner profile
(contract-call? .ExaminerScore get-examiner
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get completion rate (percentage)
(contract-call? .ExaminerScore get-completion-rate
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get accuracy rate (percentage)
(contract-call? .ExaminerScore get-accuracy-rate
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get average feedback score
(contract-call? .ExaminerScore get-average-feedback
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get overall reputation score
(contract-call? .ExaminerScore get-reputation-score
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### `register-examiner`
Registers a new security examiner in the system.
- **Caller**: Any principal (becomes the examiner)
- **Returns**: Examiner ID on success
- **Errors**: `err-already-exists` if already registered

#### `create-audit`
Creates a new audit record for a project.
- **Parameters**:
  - `project-name` (string-ascii 100): Name of the project being audited
  - `client` (principal): Client who commissioned the audit
- **Caller**: Registered, active examiner
- **Returns**: Audit ID on success
- **Errors**: `err-not-found`, `err-unauthorized`

#### `complete-audit`
Marks an audit as complete and reports vulnerability findings.
- **Parameters**:
  - `audit-id` (uint): ID of the audit to complete
  - `vulnerabilities-found` (uint): Total vulnerabilities discovered
  - `vulnerabilities-confirmed` (uint): Vulnerabilities verified by client
- **Caller**: Examiner who created the audit
- **Returns**: `true` on success
- **Errors**: `err-not-found`, `err-unauthorized`, `err-invalid-params`
- **Validation**: Confirmed vulnerabilities cannot exceed found vulnerabilities

#### `submit-feedback`
Allows clients to submit feedback for completed audits.
- **Parameters**:
  - `audit-id` (uint): ID of the completed audit
  - `score` (uint): Score from 0-100
  - `comment` (string-utf8 500): Detailed feedback
- **Caller**: Client associated with the audit
- **Returns**: `true` on success
- **Errors**: `err-not-found`, `err-unauthorized`, `err-invalid-score`, `err-already-exists`, `err-invalid-params`
- **Validation**: Audit must be completed, score must be 0-100, feedback can only be submitted once

#### `create-verification-request`
Creates a credibility verification request requiring multi-sig approval.
- **Parameters**:
  - `verification-type` (string-ascii 50): Type of verification (e.g., "certification", "credential")
  - `description` (string-utf8 500): Detailed description of the claim
- **Caller**: Registered examiner
- **Returns**: Verification ID on success
- **Errors**: `err-not-found`

#### `sign-verification`
Signs a verification request (authorized verifiers only).
- **Parameters**:
  - `verification-id` (uint): ID of the verification request
- **Caller**: Authorized verifier
- **Returns**: Current signature count on success
- **Errors**: `err-unauthorized`, `err-not-found`, `err-already-signed`, `err-invalid-params`
- **Auto-approval**: Request is automatically approved when signature threshold is met

#### `authorize-verifier`
Grants verification signing authority to a principal.
- **Parameters**:
  - `verifier` (principal): Address to authorize
- **Caller**: Contract owner only
- **Returns**: `true` on success
- **Errors**: `err-owner-only`

#### `revoke-verifier`
Removes verification signing authority from a principal.
- **Parameters**:
  - `verifier` (principal): Address to revoke
- **Caller**: Contract owner only
- **Returns**: `true` on success
- **Errors**: `err-owner-only`

#### `deactivate-examiner`
Deactivates an examiner, preventing them from creating new audits.
- **Parameters**:
  - `examiner` (principal): Examiner to deactivate
- **Caller**: Contract owner only
- **Returns**: `true` on success
- **Errors**: `err-owner-only`, `err-not-found`

### Read-Only Functions

#### `get-examiner`
Retrieves complete examiner profile and metrics.
- **Parameters**: `examiner` (principal)
- **Returns**: Examiner data map
- **Errors**: `err-not-found`

#### `get-completion-rate`
Calculates examiner's audit completion rate as a percentage.
- **Parameters**: `examiner` (principal)
- **Returns**: Completion rate (0-100)
- **Formula**: `(completed-audits / total-audits) * 100`

#### `get-accuracy-rate`
Calculates examiner's vulnerability finding accuracy as a percentage.
- **Parameters**: `examiner` (principal)
- **Returns**: Accuracy rate (0-100)
- **Formula**: `(accurate-vulnerabilities / total-vulnerabilities-found) * 100`

#### `get-average-feedback`
Calculates examiner's average client feedback score.
- **Parameters**: `examiner` (principal)
- **Returns**: Average score (0-100)
- **Formula**: `total-feedback-score / feedback-count`

#### `get-reputation-score`
Calculates composite reputation score using weighted metrics.
- **Parameters**: `examiner` (principal)
- **Returns**: Reputation score (0-100)
- **Formula**: `(completion-rate * 0.3) + (accuracy-rate * 0.4) + (avg-feedback * 0.3)`

#### `get-audit`
Retrieves audit details by ID.
- **Parameters**: `audit-id` (uint)
- **Returns**: Audit data map
- **Errors**: `err-not-found`

#### `get-feedback`
Retrieves feedback for a specific audit.
- **Parameters**: `audit-id` (uint)
- **Returns**: Feedback data map
- **Errors**: `err-not-found`

#### `get-verification-request`
Retrieves verification request details.
- **Parameters**: `verification-id` (uint)
- **Returns**: Verification request data map
- **Errors**: `err-not-found`

#### `is-authorized-verifier`
Checks if a principal is an authorized verifier.
- **Parameters**: `verifier` (principal)
- **Returns**: `true` if authorized, `false` otherwise

#### `has-signed-verification`
Checks if a verifier has signed a specific verification request.
- **Parameters**:
  - `verification-id` (uint)
  - `signer` (principal)
- **Returns**: `true` if signed, `false` otherwise

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply --manifest deployments/testnet.yaml
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deployments apply --manifest deployments/mainnet.yaml
```

### Post-Deployment Steps

1. Authorize initial verifiers:
```clarity
(contract-call? .ExaminerScore authorize-verifier 'SP...)
```

2. Verify contract deployment:
```bash
clarinet contracts check
```

3. Test basic operations with read-only calls before executing write operations

## Error Codes

- `u100` - `err-owner-only`: Operation restricted to contract owner
- `u101` - `err-not-found`: Requested entity does not exist
- `u102` - `err-unauthorized`: Caller lacks permission for this operation
- `u103` - `err-already-exists`: Entity already exists (e.g., duplicate registration)
- `u104` - `err-invalid-score`: Score out of valid range (0-100)
- `u105` - `err-insufficient-signatures`: Not enough signatures for approval
- `u106` - `err-already-signed`: Verifier has already signed this request
- `u107` - `err-invalid-params`: Invalid parameters provided

## Security Notes

### Access Control
- Only registered, active examiners can create and complete audits
- Only the examiner who created an audit can complete it
- Only the client associated with an audit can submit feedback
- Only authorized verifiers can sign verification requests
- Only the contract owner can authorize/revoke verifiers and deactivate examiners

### Data Integrity
- Examiners cannot be registered twice
- Audits cannot be completed twice
- Feedback cannot be submitted twice for the same audit
- Confirmed vulnerabilities cannot exceed found vulnerabilities
- Feedback scores are validated to be within 0-100 range

### Multi-Signature Security
- Verification requests require a minimum of 3 signatures
- Verifiers cannot sign the same request multiple times
- Requests are automatically approved upon reaching the signature threshold
- Only contract owner can manage the verifier whitelist

### Best Practices
- Regularly audit the list of authorized verifiers
- Monitor examiner activity for suspicious patterns
- Implement off-chain dispute resolution mechanisms for contested feedback
- Consider implementing time-locks for critical operations
- Maintain off-chain backup of audit metadata and verification evidence

### Known Limitations
- No built-in dispute resolution mechanism for inaccurate feedback
- Reputation scores can be gamed by creating dummy audits (mitigation: verification system)
- No time-based decay of reputation scores
- No mechanism to remove or update submitted feedback
- Contract owner has significant control (consider multi-sig ownership in production)

## Development

### Running Tests

```bash
clarinet test
```

### Local Console

```bash
clarinet console
```

### Contract Analysis

```bash
clarinet check --enable-coverage
```

## Contributing

Contributions are welcome. Please ensure:
- All tests pass
- Code follows Clarity best practices
- Security implications are carefully considered
- Documentation is updated for new features

## License

This project is provided as-is for educational and commercial use.

## Support

For issues, questions, or contributions, please open an issue in the repository.
