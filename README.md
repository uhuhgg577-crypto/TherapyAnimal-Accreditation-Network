# TherapyAnimal-Accreditation-Network

A blockchain-based system for accreditation, training, and visit verification for therapy animal programs in hospitals and schools.

## Overview

The TherapyAnimal-Accreditation-Network provides a comprehensive, transparent, and secure platform for managing therapy animal programs. Our system ensures proper accreditation, standardized assessments, training verification, visit tracking, and credential verification through blockchain technology.

## System Architecture

The platform consists of five interconnected smart contracts, each serving a specific purpose in the therapy animal ecosystem:

### 1. Program Accreditation Registry
- **Purpose**: Register therapy programs and record third-party accreditation and scope
- **Features**:
  - Program registration with detailed information
  - Third-party accreditation tracking
  - Scope definition and management
  - Accreditation status verification

### 2. Animal Temperament Assessments
- **Purpose**: Standardized temperament and suitability assessments with evaluator signatures
- **Features**:
  - Comprehensive temperament evaluation framework
  - Digital evaluator signatures for authenticity
  - Assessment scoring and categorization
  - Historical assessment tracking

### 3. Handler Training Attestations
- **Purpose**: Attestations for handler coursework, background checks, and renewals
- **Features**:
  - Training completion certificates
  - Background check verification
  - Renewal tracking and notifications
  - Skill and competency validation

### 4. Visit Log and Incident Tracking
- **Purpose**: Immutable visit logs with facility sign-off and incident reports
- **Features**:
  - Tamper-proof visit logging
  - Facility authorization and sign-off
  - Incident documentation and tracking
  - Visit analytics and reporting

### 5. Credential Verification QR
- **Purpose**: QR verification for facilities to confirm active credentials and insurance
- **Features**:
  - Quick credential verification via QR codes
  - Real-time status checking
  - Insurance coverage validation
  - Mobile-friendly verification interface

## Benefits

### For Healthcare Facilities
- **Compliance**: Ensure all therapy animals and handlers meet regulatory standards
- **Safety**: Verify temperament assessments and training certifications
- **Efficiency**: Quick credential verification through QR codes
- **Documentation**: Immutable records for liability and quality assurance

### For Therapy Animal Organizations
- **Transparency**: Open verification of accreditation and standards
- **Accountability**: Traceable assessment and training processes
- **Growth**: Standardized framework for expanding programs
- **Trust**: Blockchain-verified credentials build stakeholder confidence

### For Handlers and Volunteers
- **Recognition**: Verified training and competency attestations
- **Career Development**: Clear progression tracking and skill validation
- **Portability**: Credentials recognized across participating facilities
- **Peace of Mind**: Comprehensive incident tracking and insurance verification

## Technical Implementation

### Blockchain Technology
- **Platform**: Stacks blockchain using Clarity smart contracts
- **Security**: Immutable record-keeping and cryptographic verification
- **Transparency**: Public verification of credentials and assessments
- **Interoperability**: Cross-platform compatibility for various stakeholders

### Smart Contract Features
- **Data Integrity**: Tamper-proof storage of critical information
- **Access Control**: Role-based permissions for different user types
- **Audit Trail**: Complete history of all transactions and updates
- **Automated Validation**: Smart contract logic ensures data consistency

## Getting Started

### Prerequisites
- Stacks wallet for blockchain interactions
- Access to therapy animal program or healthcare facility
- Proper identification and authorization documents

### Installation
1. Clone this repository
2. Install dependencies: `npm install`
3. Deploy smart contracts to Stacks testnet
4. Configure your environment variables
5. Run the application: `npm start`

## Contract Deployment

Each smart contract can be deployed independently:

```bash
# Deploy all contracts
clarinet deployments apply --devnet

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage Examples

### Register a Therapy Program
```clarity
(contract-call? .program-accreditation-registry register-program 
  "Healing Paws Hospital Program" 
  "General therapy animal services for pediatric ward"
  u12345
  true)
```

### Log an Animal Assessment
```clarity
(contract-call? .animal-temperament-assessments assess-animal
  "Buddy-123"
  "Golden Retriever"
  { aggression: u1, stress-tolerance: u9, social-skills: u10 }
  "evaluator-456")
```

### Verify Handler Training
```clarity
(contract-call? .handler-training-attestations attest-training
  "handler-789"
  "Basic Therapy Animal Handling"
  u1640995200
  u1672531200)
```

## Compliance and Standards

### Regulatory Compliance
- HIPAA compliance for healthcare environments
- ADA compliance for service animal standards
- Local and state regulatory alignment
- Insurance requirement verification

### Quality Assurance
- Standardized assessment protocols
- Regular recertification requirements
- Incident tracking and analysis
- Performance metrics and reporting

## Security Considerations

### Data Protection
- Personal information encryption
- Secure credential storage
- Privacy-preserving verification methods
- GDPR compliance measures

### Access Control
- Multi-signature requirements for critical operations
- Role-based access permissions
- Time-limited authorization tokens
- Audit logging for all interactions

## Contributing

We welcome contributions from the therapy animal community, healthcare professionals, and blockchain developers. Please see our [Contributing Guidelines](CONTRIBUTING.md) for more information.

### Development Setup
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure all pass
5. Submit a pull request

## Support and Documentation

### Resources
- [Smart Contract Documentation](docs/contracts.md)
- [API Reference](docs/api.md)
- [User Guides](docs/guides/)
- [FAQ](docs/faq.md)

### Community
- GitHub Discussions for technical questions
- Community forums for general support
- Regular webinars and training sessions
- Professional development resources

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Therapy animal organizations for requirements and testing
- Healthcare facilities for compliance guidance
- Blockchain community for technical support
- Open-source contributors and maintainers

---

*Building trust in therapy animal programs through blockchain transparency and verification.*