# Tourism Analytics and Experience Management Platform

## Overview

A blockchain-based smart contract system built on Stacks for comprehensive tourism management. The platform enables tourism operators to manage destinations, track visitor experiences, monitor revenue, analyze performance metrics, and reward loyal visitors through an integrated loyalty program.

## Features

### Destination Management
- Create and configure tourism destinations with pricing and capacity limits
- Track real-time occupancy and visitor flow
- Monitor destination performance metrics and analytics
- Activate or deactivate destinations for maintenance or seasonal operations
- Bulk operations for emergency management

### Visitor Experience Tracking
- Record individual visits with duration, ratings, and reviews
- Automated loyalty point rewards based on engagement
- Visitor verification system for enhanced privileges
- Comprehensive visitor profiles with behavioral data
- Historical visit records for personalized experiences

### Analytics and Reporting
- Daily metrics aggregation per destination
- Monthly analytics summaries
- Platform-wide statistics and KPIs
- Occupancy rate calculations
- Popularity scoring system
- Performance reports with revenue analysis

### Revenue Management
- Automated admission fee collection
- Real-time revenue tracking per destination
- Platform-wide revenue monitoring
- Revenue per visit calculations

## Technical Specifications

### Constants and Limits
- Maximum tracked destinations: 100
- Maximum admission price: 1,000,000 tokens
- Maximum visit duration: 86,400 blocks (approximately 1 day)
- Loyalty reward premium: 10 points (for ratings above 3)
- Loyalty reward standard: 5 points
- Rating threshold for premium: 3 stars

### Data Structures

#### Destination Records
Stores complete destination information including name, category, location, pricing, capacity limits, visitor counts, revenue totals, ratings, and operational status.

#### Visitor Accounts
Maintains visitor profiles with total visits, spending history, preferred categories, loyalty points, and verification status.

#### Visit Records
Individual transaction records containing visitor information, destination details, timestamps, duration, payment amounts, ratings, and optional reviews.

#### Daily Metrics
Aggregated daily statistics per destination including visitor counts, revenue totals, average duration, and average ratings.

#### Monthly Analytics
Long-term performance summaries with total visitors, revenue, ratings, and peak activity days.

## Public Functions

### Administrative Functions

#### create-destination
Creates a new tourism destination with validation.

Parameters:
- name: Destination name (string, max 100 characters)
- category: Category type (string, max 50 characters)
- location: Physical location (string, max 100 characters)
- entry-price: Admission fee in tokens (uint)
- capacity-limit: Maximum concurrent visitors (uint)

Returns: New destination ID

Restrictions: Contract owner only

#### update-destination-status
Updates the operational status of a destination.

Parameters:
- destination-id: Target destination identifier (uint)
- is-active: New status flag (bool)

Returns: Success confirmation

Restrictions: Contract owner only

#### verify-visitor
Grants verified status to a visitor account.

Parameters:
- wallet-address: Visitor's wallet address (principal)

Returns: Success confirmation

Restrictions: Contract owner only

#### deactivate-all-destinations
Emergency function to deactivate all destinations simultaneously.

Returns: Success confirmation

Restrictions: Contract owner only

#### reactivate-all-destinations
Reactivates all destinations after maintenance.

Returns: Success confirmation

Restrictions: Contract owner only

### Visitor Functions

#### record-visit
Records a complete visitor experience with automatic metric updates.

Parameters:
- destination-id: Destination identifier (uint)
- duration: Visit length in blocks (uint)
- rating: Experience rating 1-5 stars (uint)
- review: Optional text review (optional string, max 500 characters)

Returns: Visit ID

Features:
- Validates destination availability and capacity
- Processes admission fees
- Awards loyalty points
- Updates all relevant analytics
- Enforces business rules

#### check-out
Decrements current visitor count when departing.

Parameters:
- destination-id: Destination identifier (uint)

Returns: Success confirmation

## Read-Only Functions

### get-destination
Retrieves complete destination information by ID.

### get-visitor
Retrieves visitor profile and statistics by wallet address.

### get-visit
Retrieves specific visit record by visit ID.

### get-daily-stats
Retrieves daily performance metrics for a destination.

Parameters:
- date: Day number (uint)
- destination-id: Destination identifier (uint)

### get-monthly-stats
Retrieves monthly aggregated analytics.

Parameters:
- year: Year (uint, must be greater than 2020)
- month: Month number 1-12 (uint)
- destination-id: Destination identifier (uint)

### get-platform-stats
Returns platform-wide statistics including total visitors, destinations, revenue, and current ID counters.

### get-occupancy-rate
Calculates current occupancy as a percentage of capacity.

### get-loyalty-tier
Determines visitor loyalty tier based on accumulated points.

Tiers:
- Bronze: 0-19 points
- Silver: 20-49 points
- Gold: 50-99 points
- Platinum: 100+ points

### get-popularity-score
Calculates destination popularity combining visits, ratings, and revenue.

Formula: (visits × 3) + (average rating × 2) + (revenue / 1000)

### get-visit-count
Returns total historical visits for a destination.

### get-performance-report
Generates comprehensive performance report including destination details, occupancy rate, popularity score, and revenue per visit.

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u100): Caller lacks required permissions
- ERR-INVALID-DESTINATION-DATA (u101): Destination data validation failed
- ERR-INVALID-VISITOR-DATA (u102): Visitor data validation failed
- ERR-INVALID-RATING-VALUE (u103): Rating outside valid range (1-5)
- ERR-RECORD-ALREADY-EXISTS (u104): Duplicate record detected
- ERR-RECORD-NOT-FOUND (u105): Requested record does not exist
- ERR-INVALID-AMOUNT-VALUE (u106): Amount outside valid range
- ERR-INSUFFICIENT-CAPACITY (u107): Destination at maximum capacity

## Usage Examples

### Creating a Destination
```clarity
(contract-call? .tourism-platform create-destination 
  "Beach Resort" 
  "Beach" 
  "Coastal Area" 
  u50000 
  u500)
```

### Recording a Visit
```clarity
(contract-call? .tourism-platform record-visit 
  u1 
  u720 
  u4 
  (some "Great experience, highly recommend!"))
```

### Checking Out
```clarity
(contract-call? .tourism-platform check-out u1)
```

### Viewing Performance
```clarity
(contract-call? .tourism-platform get-performance-report u1)
```

## Security Considerations

- All administrative functions restricted to contract owner
- Input validation on all parameters
- Capacity checks prevent overbooking
- Safe arithmetic operations with overflow protection
- Visitor verification system for enhanced security

## Deployment Notes

- Deploy with appropriate initial configuration
- Contract owner is set to deployment transaction sender
- Ensure sufficient capacity for destination registry
- Monitor platform statistics for scaling needs
- Regular backup of critical metrics recommended

## Integration Guidelines

- Use read-only functions for dashboard displays
- Implement proper error handling for all function calls
- Cache frequently accessed data to reduce blockchain queries
- Monitor occupancy rates for dynamic pricing strategies
- Leverage analytics for business intelligence reporting