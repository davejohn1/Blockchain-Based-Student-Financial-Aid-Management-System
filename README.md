# Blockchain-Based Student Financial Aid Management System

A comprehensive decentralized system for managing student financial aid, scholarships, loans, and tuition payments on the Stacks blockchain using Clarity smart contracts.

## System Overview

This system consists of five interconnected smart contracts that handle different aspects of student financial aid:

### 1. Scholarship Distribution Contract (`scholarship-distribution.clar`)
- Automates merit-based and need-based scholarship payments
- Manages scholarship pools and eligibility criteria
- Handles automatic disbursements to qualified students
- Tracks scholarship usage and remaining balances

### 2. Student Loan Servicing Contract (`student-loan-servicing.clar`)
- Manages loan disbursements and repayment tracking
- Calculates interest rates and payment schedules
- Handles loan status updates and payment processing
- Maintains loan history and balance information

### 3. Financial Aid Eligibility Verification Contract (`financial-aid-eligibility.clar`)
- Determines qualification for federal and state financial assistance
- Validates student eligibility criteria
- Manages aid application processing
- Tracks aid distribution limits and usage

### 4. Work-Study Program Coordination Contract (`work-study-coordination.clar`)
- Manages student employment opportunities
- Handles work-study payroll processing
- Tracks work hours and payment calculations
- Maintains employer and student records

### 5. Tuition Payment Processing Contract (`tuition-payment-processing.clar`)
- Processes tuition payments and fee collection
- Manages payment plans and installment schedules
- Handles refunds and payment adjustments
- Tracks payment history and outstanding balances

## Key Features

- **Transparency**: All transactions and aid distributions are recorded on the blockchain
- **Automation**: Smart contracts automate payment processing and eligibility verification
- **Security**: Cryptographic security ensures data integrity and prevents fraud
- **Efficiency**: Reduces administrative overhead and processing time
- **Auditability**: Complete audit trail for all financial aid activities

## Contract Architecture

Each contract is designed to be independent while maintaining data consistency across the system:

- **Data Maps**: Store student records, aid information, and transaction history
- **Public Functions**: Handle external interactions and state changes
- **Read-Only Functions**: Provide data access without state modification
- **Error Handling**: Comprehensive error codes for different failure scenarios
- **Access Control**: Role-based permissions for administrators and students

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation
\`\`\`bash
git clone <repository-url>
cd student-aid-blockchain
npm install
\`\`\`

### Testing
\`\`\`bash
npm test
\`\`\`

### Deployment
\`\`\`bash
clarinet deploy
\`\`\`

## Usage Examples

### Scholarship Distribution
\`\`\`clarity
;; Apply for scholarship
(contract-call? .scholarship-distribution apply-scholarship u1000 "merit-based")

;; Check scholarship status
(contract-call? .scholarship-distribution get-scholarship-status tx-sender)
\`\`\`

### Loan Management
\`\`\`clarity
;; Apply for student loan
(contract-call? .student-loan-servicing apply-loan u5000 u5)

;; Make loan payment
(contract-call? .student-loan-servicing make-payment u500)
\`\`\`

### Tuition Payment
\`\`\`clarity
;; Pay tuition
(contract-call? .tuition-payment-processing pay-tuition u3000)

;; Set up payment plan
(contract-call? .tuition-payment-processing setup-payment-plan u6000 u6)
\`\`\`

## Error Codes

Each contract uses standardized error codes:
- `u100-199`: General errors
- `u200-299`: Permission errors
- `u300-399`: Validation errors
- `u400-499`: State errors
- `u500-599`: Payment errors

## Security Considerations

- All functions include proper input validation
- Access control prevents unauthorized modifications
- Payment functions include balance checks
- State changes are atomic and consistent

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details
