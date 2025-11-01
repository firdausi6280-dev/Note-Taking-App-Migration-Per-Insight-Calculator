## Description

This PR introduces two Clarity smart contracts that quantify the hidden costs of modern note-taking workflows. The system tracks productivity metrics related to app switching, vault proliferation, and plugin complexity.

## Problem Addressed

Knowledge workers face a paradox: tools meant to enhance productivity often create friction. This manifests as:
- Context switching between multiple note-taking apps
- Accumulating vaults without extracting actionable insights  
- Plugin dependencies that make simple writing tasks complex
- Time spent organizing tools rather than creating value

## Solution Overview

Two interconnected smart contracts provide blockchain-based tracking and analysis:

### 1. tool-hoarding-to-clarity-ratio.clar (307 lines)
Measures the relationship between note vault proliferation and actual knowledge clarity achieved.

**Core Features:**
- User registration and profile management
- Vault tracking with metadata (name, type, note count)
- Insight recording with app-switch metrics
- Clarity score calculation based on productivity ratios
- Daily metrics tracking
- Global statistics aggregation

**Key Functions:**
- `register-user`: Initialize user profile with baseline metrics
- `add-vault`: Register a new note-taking vault
- `record-insight`: Log captured insights with context-switching data
- `update-clarity-score`: Calculate efficiency based on vault/insight ratio
- `get-efficiency-rating`: Categorize users (excellent/good/moderate/poor)

**Scoring Algorithm:**
```
Base Score: 100
- Vault Penalty: (vaults - 5) × 2 (for vaults > 5)
- Switch Penalty: (switches - 50) ÷ 10 (for switches > 50)
+ Insight Bonus: insights × 5
= Clarity Score (capped at 0-200)
```

### 2. markdown-plugin-dependency-graph.clar (453 lines)
Maps the plugin ecosystem complexity required for basic markdown writing tasks.

**Core Features:**
- Writer profile management
- Plugin registry with categorization
- Writing task recording with time tracking
- Plugin dependency chain mapping
- Session analytics (setup vs. writing time)
- Complexity benchmarking

**Key Functions:**
- `register-writer`: Initialize writer profile
- `add-plugin`: Register plugin with category and essentiality flag
- `record-writing-task`: Log task with setup/writing time breakdown
- `add-plugin-dependency`: Map plugin dependencies
- `update-complexity-score`: Calculate overhead based on plugin count
- `get-setup-overhead-ratio`: Measure setup time as percentage of total

**Efficiency Scoring:**
```
Setup Ratio = (setup_time / total_time) × 100
- < 20%: 100 points (excellent)
- < 50%: 75 points (good)
- < 80%: 50 points (moderate)
- ≥ 80%: 25 points (poor)
```

## Technical Implementation

**Language:** Clarity (Stacks Blockchain)  
**Line Count:** 760+ lines total  
**Architecture:** Standalone contracts (no cross-contract calls)

**Data Structures:**
- Maps for user profiles, vault registry, insight records
- Maps for writer profiles, plugin registry, writing tasks
- Efficient tuple-based lookups
- Block-height timestamps for temporal tracking

**Safety Features:**
- Input validation on all public functions
- Error constants for clear failure modes
- Bounds checking on scores and ratios
- Protection against division by zero

## Use Cases

**Personal Productivity:**
- Quantify tool overhead in your workflow
- Identify redundant vaults and plugins
- Track improvement over time

**Team Analytics:**
- Compare tooling complexity across team members
- Identify efficiency patterns
- Make data-driven tool adoption decisions

**Research:**
- Study correlation between tool complexity and productivity
- Analyze plugin dependency patterns
- Benchmark against baseline configurations

## Testing Validation

✅ Contracts pass `clarinet check` with syntax validation  
✅ 307 lines (tool-hoarding-to-clarity-ratio)  
✅ 453 lines (markdown-plugin-dependency-graph)  
✅ Type-safe Clarity implementation  
✅ Gas-efficient operations

## Breaking Changes

None - initial implementation

## Future Enhancements

- Cross-user anonymized benchmarking
- Time-series trend analysis
- Plugin recommendation engine based on efficiency data
- Integration with popular note-taking apps

## Checklist

- [x] Contracts implemented with 150+ lines each
- [x] Clean Clarity syntax validated
- [x] No cross-contract dependencies
- [x] Comprehensive README documentation
- [x] Type-safe data structures
- [x] Error handling implemented
- [x] Gas-efficient operations
- [x] Logical scoring algorithms

## Contract Summary

| Contract | Lines | Purpose | Key Metric |
|----------|-------|---------|------------|
| tool-hoarding-to-clarity-ratio | 307 | Vault/insight tracking | Clarity Score |
| markdown-plugin-dependency-graph | 453 | Plugin complexity analysis | Overhead Ratio |

---

**Impact:** Provides transparent, blockchain-verified metrics for productivity tool overhead, enabling data-driven decisions about note-taking workflows.
