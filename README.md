
A decentralized platform for recording and managing immutable ratings between freelancers and employers on the Stacks blockchain.

## Overview

This smart contract provides a trustless reputation system where freelancers and employers can leave verified reviews for each other after completing work engagements. All ratings are permanently stored on-chain, creating an auditable history that cannot be manipulated or deleted.

## Key Features

### Profile Management
- User registration with profile metadata
- Track total engagements and average ratings
- Public profile visibility for reputation verification

### Engagement Workflow
- Employers create work engagements with defined scope
- Freelancers accept or decline opportunities
- Either party can mark work as complete
- Mutual confirmation required before review submission

### Rating System
- Five-star rating scale (1-5)
- Written feedback attached to each review
- Bidirectional reviews (employer rates freelancer, freelancer rates employer)
- Automatic reputation score calculation
- Immutable review storage

### Dispute Resolution
- Flag suspicious or malicious reviews
- Track dispute counts per user
- Community-driven moderation signals

## Contract Functions

### Read-Only Functions
- `get-user-profile` - Retrieve user registration details and stats
- `get-engagement` - View engagement details by ID
- `get-review` - Access review content and ratings
- `calculate-average-rating` - Compute user's current reputation score
- `is-engagement-complete` - Check if both parties confirmed completion

### Public Functions
- `register-user` - Create profile with display name
- `create-engagement` - Employer initiates new work opportunity
- `accept-engagement` - Freelancer confirms participation
- `mark-complete` - Signal work completion
- `submit-review` - Leave rating and feedback after completion
- `flag-review` - Report problematic reviews

## Data Structures

### User Profile
- Principal address
- Display name
- Total engagements completed
- Cumulative rating score
- Dispute flags received

### Engagement Record
- Unique engagement ID
- Employer and freelancer principals
- Description of work
- Status tracking (pending, active, complete)
- Completion confirmations from both parties

### Review Entry
- Engagement reference ID
- Reviewer and reviewee principals
- Star rating (1-5)
- Text feedback
- Block height timestamp
- Flag count

## Usage Example

1. Both parties register: `(register-user "Alice Dev")` and `(register-user "Bob Company")`
2. Employer creates engagement: `(create-engagement u1 "Build landing page")`
3. Freelancer accepts: `(accept-engagement u1)`
4. Complete work and mark done: `(mark-complete u1)` from both sides
5. Submit reviews: `(submit-review u1 u5 "Excellent quality work")`

## Security Considerations

- Only engagement participants can modify records
- Reviews locked until mutual completion confirmation
- One review per person per engagement
- All state changes emit events for off-chain indexing

## Development Setup

```bash
# Check contract syntax
clarinet check

# Run test suite
npm test

# Deploy to devnet
clarinet integrate
```

## License

MIT License - Open source and free to use
