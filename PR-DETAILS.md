## Summary

Implementation of two smart contracts that track and quantify productivity disruptions caused by notifications and tab switching. These contracts provide on-chain analytics for context switching patterns.

## Changes

### Contracts Added

#### 1. notification-fractal-fragmentation.clar (294 lines)
- **Purpose**: Measures the attention cost of every ping, ding, and zing
- **Core Features**:
  - Log interruption events with categorization (email, chat, phone, social, calendar, other)
  - Calculate attention costs based on recovery time and interruption type
  - Track user statistics including cumulative costs and average recovery times
  - Aggregate daily interruption patterns with peak hour detection
  - Generate productivity scores (0-100) based on interruption history
  - Analyze interruption trends over time
- **Data Structures**:
  - interruption-records: Individual interruption events
  - user-statistics: Per-user aggregated metrics
  - type-statistics: Pattern analysis by interruption type
  - daily-aggregates: Day-by-day breakdown with peak hours
- **Public Functions**:
  - `log-interruption`: Record new interruption with timestamp and recovery time
  - `resolve-interruption`: Mark interruption as resolved
- **Read-only Functions**:
  - `get-interruption`, `get-user-stats`, `get-type-stats`, `get-daily-stats`
  - `get-global-stats`: System-wide statistics
  - `calculate-productivity-score`: 0-100 score based on interruption patterns
  - `get-user-trend`: Historical trend analysis

#### 2. tab-hop-latency-mapper.clar (380 lines)
- **Purpose**: Visualizes average time between 'just checking' and 'where was I?'
- **Core Features**:
  - Session-based tracking for focused work periods
  - Log tab switches with category classification (work, social, news, video, shopping, other)
  - Calculate return-to-task latency for each context switch
  - Track category-specific switching patterns
  - Generate focus scores per session
  - Identify hourly distraction patterns
  - Calculate distraction index metrics
- **Data Structures**:
  - tab-switches: Individual switch events with completion tracking
  - session-data: Work session metrics with focus scores
  - user-metrics: Cross-session user analytics
  - category-patterns: Most common switching behaviors
  - hourly-patterns: Time-of-day analysis
- **Public Functions**:
  - `start-session`: Begin tracking a work session
  - `log-tab-switch`: Record context switch event
  - `complete-tab-switch`: Log return time and calculate latency
  - `end-session`: Finalize session with focus score calculation
- **Read-only Functions**:
  - `get-switch`, `get-session`, `get-user-metrics`
  - `get-category-pattern`, `get-hourly-pattern`
  - `get-global-stats`: Platform-wide metrics
  - `calculate-distraction-index`: Quantified distraction level (0-100)

### Technical Implementation

- **Language**: Clarity smart contract language
- **Lines of Code**: 674+ lines across both contracts
- **Testing**: Test scaffolding created for both contracts
- **Validation**: All contracts pass `clarinet check` with only minor warnings for unchecked data (expected for user input)

### Architecture Decisions

- **No Cross-Contract Dependencies**: Both contracts operate independently
- **No Trait Usage**: Simplified implementation without trait requirements
- **Pure Clarity**: Only uses native Clarity functions and data structures
- **Helper Functions**: Custom `min-uint` and `max-uint` implementations for comparisons

## Testing

Run contract validation:
```bash
clarinet check
```

Run unit tests:
```bash
npm install
npm test
```

## Impact

These contracts enable:
- Quantifiable measurement of productivity costs from interruptions
- Data-driven insights into focus patterns
- On-chain accountability for deep work practices
- Pattern recognition for optimal work scheduling
- Historical trend analysis for productivity optimization

## Notes

- Contracts use unsigned integers for all numeric values
- Timestamps are expected in Unix epoch format (seconds)
- String descriptions are limited to 100 ASCII characters
- Focus scores and productivity scores range from 0 (worst) to 100 (best)
- All statistics are immutable once recorded on-chain
