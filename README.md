A blockchain-based solution for tracking and reporting the physical condition of educational facilities to ensure transparent funding allocation and maintenance prioritization.

## Overview

This smart contract system enables education authorities, auditors, and stakeholders to maintain an immutable record of school infrastructure conditions. The platform supports facility registration, condition assessments, funding requests, and transparent audit trails.

## Core Functionality

### School Registration
- Register educational facilities with unique identifiers
- Store location, capacity, and facility metadata
- Track responsible administrators and maintenance teams
- Maintain historical records of all registered schools

### Infrastructure Audits
- Record comprehensive condition assessments
- Document structural integrity, safety compliance, and maintenance needs
- Attach severity ratings and priority levels
- Link photographic evidence and inspection reports via IPFS hashes
- Timestamp all audit entries for accountability

### Funding Management
- Submit funding requests based on audit findings
- Track allocation status and disbursement
- Require audit evidence for funding approval
- Monitor spending and completion of repairs
- Generate reports for budget planning

### Access Control
- Role-based permissions for auditors, administrators, and reviewers
- Multi-signature approval workflows for high-value funding
- Emergency override capabilities for critical safety issues
- Audit trail of all administrative actions

## Data Structures

**School Record**: Facility identification, location, enrollment capacity, condition status
**Audit Report**: Inspector details, assessment date, condition scores, findings, recommendations
**Funding Request**: Required amount, justification, supporting audit references, approval status
**Maintenance Log**: Repair history, contractor information, completion dates, cost tracking

## Security Features

- Immutable audit records prevent data tampering
- Permission-gated functions protect sensitive operations
- Verification requirements for fund disbursement
- Time-locked approvals for transparency
- Emergency escalation protocols

## Use Cases

1. Annual facility condition assessments
2. Emergency safety inspection reporting
3. Budget allocation for repairs and renovations
4. Compliance verification for building codes
5. Historical trend analysis for infrastructure planning
6. Transparent public reporting of facility conditions
7. Grant application supporting documentation

## Technical Details

- Built with Clarity smart contract language
- Deploys on Stacks blockchain
- Utilizes principal-based authentication
- Employs maps for efficient data retrieval
- Implements counters for unique ID generation

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js environment

### Installation
```bash
cd school-infrastructure-audit
clarinet check
```

### Running Tests
```bash
clarinet test
```

### Deployment
Configure deployment settings in `Clarinet.toml` and deploy to your target network.

## Contract Functions

**Administrative**: register-school, assign-auditor, update-permissions
**Auditing**: submit-audit, update-condition-score, flag-critical-issue
**Funding**: request-funding, approve-funding, disburse-funds, mark-complete
**Reporting**: get-school-info, get-audit-history, get-funding-status, generate-report

## Compliance

This system supports compliance with educational facility standards, safety regulations, and financial transparency requirements mandated by education authorities.

## License

MIT License - Open source for educational and governmental use
