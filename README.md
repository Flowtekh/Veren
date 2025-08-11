# Veren Smart Contract

**Automated Risk Management and Settlement Engine for Renewable Energy Derivatives**

Veren is a sophisticated smart contract built on the Stacks blockchain that provides automated settlement, risk management, and portfolio optimization capabilities for renewable energy derivatives trading. It serves as a subsidiary contract to the GreenFutures derivatives platform, handling the complex computational and risk management aspects of energy trading.

## Overview

Veren transforms traditional energy derivatives trading by introducing automated settlement mechanisms, real-time risk assessment, and intelligent portfolio optimization. The contract eliminates manual intervention in routine trading operations while maintaining comprehensive risk controls and compliance monitoring.

## Core Features

### Automated Settlement System
- **Scheduled Settlements**: Pre-schedule contract settlements based on block height triggers
- **Settlement Queue Management**: Intelligent queuing system for batch processing multiple settlements
- **Gas Optimization**: Automated gas estimation and fee management for settlement operations
- **Settlement History**: Complete audit trail of all settlement activities

### Advanced Risk Management
- **Real-time Risk Assessment**: Continuous monitoring of portfolio risk metrics including Value at Risk (VaR) and maximum drawdown
- **Position Monitoring**: Track individual position performance with automated alerts
- **Risk Profiling**: Customizable risk tolerance settings per trader
- **Liquidation Warnings**: Automated alerts when positions approach liquidation thresholds

### Portfolio Optimization
- **Automated Rebalancing**: Portfolio rebalancing based on predefined target allocations
- **Diversification Scoring**: Quantitative measurement of portfolio diversification
- **Performance Analytics**: Sharpe ratio calculations and volatility tracking
- **Correlation Analysis**: Inter-asset correlation monitoring for risk management

### Authorization & Security
- **Role-based Access**: Granular permissions for settlement operations and risk management
- **Emergency Controls**: Emergency mode to halt all automated operations
- **Settlement Limits**: Configurable limits on automated settlement amounts
- **Authorization Revocation**: Ability to revoke access for compromised accounts

## Contract Architecture

### Risk Levels
- **RISK_LOW (1)**: Conservative risk profile with minimal exposure
- **RISK_MEDIUM (2)**: Moderate risk tolerance with balanced exposure
- **RISK_HIGH (3)**: Aggressive risk profile requiring close monitoring
- **RISK_CRITICAL (4)**: Maximum risk level triggering immediate intervention

### Settlement Status
- **SETTLEMENT_SCHEDULED (1)**: Settlement queued for future execution
- **SETTLEMENT_PROCESSING (2)**: Settlement currently being executed
- **SETTLEMENT_COMPLETED (3)**: Settlement successfully completed
- **SETTLEMENT_FAILED (4)**: Settlement execution failed

### Position Status
- **POSITION_ACTIVE (1)**: Position currently open and trading
- **POSITION_PENDING_SETTLEMENT (2)**: Position awaiting settlement
- **POSITION_SETTLED (3)**: Position closed and settled
- **POSITION_LIQUIDATED (4)**: Position force-closed due to risk

## Key Functions

### Administrative Functions

#### `set-greenfutures-contract`
Establishes integration with the main GreenFutures contract for data synchronization and settlement coordination.

#### `authorize-settler` / `revoke-settler`
Manages authorized accounts that can execute automated settlements, with configurable settlement limits.

#### `toggle-emergency-mode`
Emergency shutdown mechanism that halts all automated operations while preserving read-only access.

### Settlement Operations

#### `schedule-settlement`
Schedules a settlement for future execution based on specified trigger conditions and price estimates.

#### `execute-settlement`
Executes a scheduled settlement, updating all relevant contract states and participant balances.

### Risk Management

#### `assess-trader-risk`
Performs comprehensive risk analysis for a trader's portfolio, calculating VaR, drawdown, and concentration risk.

#### `update-position-monitor`
Updates real-time position monitoring data including current values, PnL, and risk scores.

#### `set-risk-profile`
Allows traders to configure their risk tolerance, position limits, and automated rebalancing preferences.

### Portfolio Management

#### `rebalance-portfolio`
Executes portfolio rebalancing based on target weight allocations and current market conditions.

## Data Structures

### Settlement Records
Track all scheduled and executed settlements with comprehensive metadata including trigger conditions, execution status, and participant information.

### Risk Assessments
Store detailed risk analysis results with validity periods and actionable recommendations for risk mitigation.

### Position Monitors
Real-time tracking of individual trading positions with automated risk scoring and liquidation alerts.

### Portfolio Analytics
Advanced analytics data including diversification scores, performance metrics, and correlation matrices.

### Trader Risk Profiles
Customizable risk management settings per trader including tolerance levels, position limits, and automated features.

## Configuration Parameters

### Settlement Window
Default 720 blocks (approximately 5 days) for settlement scheduling, configurable between 1-30 days.

### Risk Exposure Limits
Maximum exposure limit of 500,000 microSTX (5,000 STX) per trader, adjustable by contract owner.

### Liquidation Threshold
Default 85% margin utilization triggers liquidation warnings, configurable between 50-95%.

### Risk Buffer
15% risk buffer for position sizing calculations to prevent overexposure.

## Integration Points

### GreenFutures Compatibility
Designed for seamless integration with the GreenFutures derivatives contract, sharing energy type constants and position management patterns.

### Oracle Integration
Ready for integration with price oracles for automated settlement price discovery and risk calculations.

### External Notifications
Structured for integration with external notification systems for risk alerts and liquidation warnings.

## Error Handling

The contract implements comprehensive error handling with specific error codes for different failure scenarios:

- **ERR_UNAUTHORIZED (300)**: Insufficient permissions for requested operation
- **ERR_NOT_FOUND (301)**: Requested resource does not exist
- **ERR_INVALID_AMOUNT (302)**: Invalid numerical input or calculation result
- **ERR_SETTLEMENT_FAILED (305)**: Settlement operation could not be completed
- **ERR_THRESHOLD_EXCEEDED (307)**: Operation exceeds configured limits
- **ERR_RISK_LIMIT_EXCEEDED (311)**: Risk exposure exceeds maximum allowed levels

## Security Considerations

### Access Control
All sensitive operations require proper authorization with role-based access control preventing unauthorized modifications.

### Emergency Procedures
Emergency mode capability allows immediate shutdown of all automated operations while preserving data integrity.

### Input Validation
Comprehensive input validation prevents malformed data from corrupting contract state or causing calculation errors.

### Arithmetic Safety
Safe arithmetic operations with overflow protection and division-by-zero prevention throughout all calculations.

