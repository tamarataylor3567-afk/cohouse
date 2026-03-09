
CoHouse is a decentralized autonomous organization (DAO) designed for housing cooperatives to manage shared property ownership, community governance, and resource allocation on the blockchain. This smart contract enables cooperative members to participate in democratic decision-making, manage membership, allocate housing units, collect contributions, and govern community resources transparently.

## Key Features

### Membership Management
- Join the cooperative by staking membership fees
- Active and inactive membership statuses
- Member reputation tracking based on participation
- Membership withdrawal with proper settlement

### Democratic Governance
- Create and vote on proposals for cooperative decisions
- Proposal types: general decisions, budget allocation, unit assignments, rule changes
- Time-bound voting periods with quorum requirements
- Execution of approved proposals

### Housing Unit Management
- Register and track cooperative housing units
- Assign units to members through governance
- Unit maintenance fee tracking
- Occupancy status monitoring

### Financial Management
- Contribution collection from members
- Treasury management for cooperative funds
- Budget proposals and allocation
- Transparent fund tracking

### Reputation System
- Track member participation in governance
- Reward active community involvement
- Influence based on contribution history

## Technical Details

**Contract:** `cohouse-dao.clar`
**Language:** Clarity
**Platform:** Stacks Blockchain

## Usage

### Joining the Cooperative
Members join by calling `join-cooperative` with the required membership stake.

### Creating Proposals
Any member can create proposals using `create-proposal` with details about the decision being made.

### Voting
Members vote on active proposals using `vote-on-proposal` during the voting period.

### Managing Units
Housing units are registered and assigned through governance proposals.

### Contributing Funds
Members contribute monthly fees using `contribute-funds` to support cooperative operations.

## Development

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Setup
```bash
clarinet new cohouse
cd cohouse
clarinet contract new cohouse-dao
```

### Testing
```bash
clarinet check
clarinet test
```

## Project Structure
```
cohouse/
├── contracts/
│   └── cohouse-dao.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations
- All financial operations are tracked on-chain
- Proposal execution requires quorum and majority approval
- Member stakes ensure commitment to the cooperative
- Administrative functions are protected by ownership checks

## License
MIT

## Contributing
Contributions to improve the cooperative governance model are welcome through community proposals.
