# HealthKitDemo

A comprehensive iOS health tracking application built with SwiftUI, following MVVM architecture and integrating with Apple HealthKit and Realm database. This app provides real-time health monitoring, progress tracking, and achievement systems for iOS devices.

## Features

### 🏃‍♂️ Health Metrics Tracking
- **Step Counting**: Real-time step tracking with HealthKit integration
- **Heart Rate Monitoring**: Latest and average heart rate data
- **Active Energy**: Track calories burned through activity
- **Sleep Analysis**: Monitor sleep hours and patterns
- **Distance Tracking**: Walking and running distance
- **Flights Climbed**: Track stairs climbed
- **Manual Entry**: Add steps manually when needed

### 📱 Apple HealthKit Integration
- Seamless synchronization with Apple Health app
- Background data delivery and automatic updates
- Real-time health data permissions management
- Device connection management (iPhone, Apple Watch)
- Observer queries for instant data updates
- Background sync every 15 minutes (configurable)
- HealthKit background delivery support

### 📊 Dashboard & Analytics
- **Real-time Dashboard**: Comprehensive overview of all health metrics
- **Daily Goals**: Configurable daily step goals (default: 10,000 steps)
- **Weekly Progress**: Track weekly goals (default: 70,000 steps)
- **Progress Visualization**: 
  - Circular progress rings
  - Linear progress bars
  - Multi-metric progress views
- **Statistics Cards**: Quick view of steps, heart rate, energy, and sleep
- **Weekly Charts**: Visual representation of weekly trends
- **Achievement System**: Unlock achievements for milestones

### 🎯 Achievement System
- Daily goal achievements (10,000 steps)
- Weekly goal achievements (70,000 steps)
- Step milestones (15,000+ steps)
- Consistency tracking (7-day streaks)
- Achievement categories: Daily, Weekly, Milestone, Consistency
- Local notifications for achievements

### 🗄️ Data Management
- **Realm Database**: Complete local data persistence
- **Offline Storage**: All data stored locally on device
- **Data Export**: Export health data in JSON/CSV formats
- **Data Cleanup**: Automatic cleanup of old data (90+ days)
- **Privacy-First**: No cloud sync, all data stays on device
- **Backup & Restore**: Export and import capabilities

### ⚙️ Settings & Permissions
- Comprehensive permissions management
- Background sync toggle
- Manual sync trigger
- Data export functionality
- Reset all data option
- Privacy policy and support links
- App version and build information

## Architecture

### MVVM Structure
```
HealthKitDemo/
├── App/
│   └── HealthKitDemoApp.swift          # App entry point
├── Models/
│   └── HealthDataModels.swift          # Realm models & DTOs
├── ViewModels/
│   └── HealthViewModel.swift           # Main view model
├── Views/
│   ├── ContentView.swift               # Tab navigation
│   ├── DashboardView.swift             # Main dashboard
│   ├── StepCounterView.swift           # Step tracking view
│   ├── WeeklyProgressView.swift        # Weekly analytics
│   ├── PermissionsView.swift           # Settings & permissions
│   ├── DataExportView.swift            # Data export
│   ├── GoalSettingsView.swift          # Goal configuration
│   ├── ManualStepEntryView.swift       # Manual entry
│   ├── DetailedProgressView.swift      # Detailed progress
│   ├── ProgressBarView.swift           # Progress components
│   ├── ProgressRingView.swift          # Circular progress
│   ├── MultiProgressRingView.swift     # Multi-metric rings
│   ├── ProgressSegmentView.swift       # Segmented progress
│   ├── StatsCard.swift                 # Statistics cards
│   ├── AchievementCard.swift           # Achievement display
│   ├── WeeklyAchievementCard.swift     # Weekly achievements
│   ├── GoalInfoCard.swift              # Goal information
│   ├── OverviewCard.swift              # Overview cards
│   ├── MetricButton.swift              # Metric buttons
│   ├── MilestoneRow.swift              # Milestone rows
│   ├── WeeklyGoalRow.swift             # Weekly goal rows
│   ├── PermissionRow.swift             # Permission rows
│   └── QuickActionButton.swift         # Quick action buttons
├── Managers/
│   ├── HealthKitManager.swift          # HealthKit integration
│   ├── RealmManager.swift              # Database operations
│   └── BackgroundSyncManager.swift     # Background sync
├── Utils/
│   ├── Enums.swift                     # Enums & error types
│   └── Helpers.swift                   # Helper functions
└── Resources/
    ├── Info.plist                      # App configuration
    ├── HealthKitDemo.entitlements      # Capabilities
    └── Assets.xcassets/                # Images & colors
```

## Key Components

### HealthKitManager (`HealthKitManager.swift`)
- **Singleton pattern** for centralized HealthKit access
- **Authorization Management**: Request and check HealthKit permissions
- **Data Fetching**: 
  - Today's health data (steps, heart rate, energy, sleep)
  - Weekly health data aggregation
  - Individual metric queries with async/await
- **Observer Queries**: Real-time updates when HealthKit data changes
- **Background Delivery**: Enable background data delivery
- **Manual Data Entry**: Save steps manually to HealthKit
- **Device Management**: Track connected devices (iPhone, Apple Watch)
- **Supported Metrics**:
  - Step Count (read/write)
  - Heart Rate (read)
  - Active Energy (read/write)
  - Sleep Analysis (read)
  - Distance Walking/Running (read)
  - Flights Climbed (read)

### RealmManager (`RealmManager.swift`)
- **Singleton pattern** for database access
- **CRUD Operations**: Create, read, update, delete operations
- **Data Queries**: 
  - Today's health data
  - Weekly health data
  - Date range queries
  - Achievement queries
- **Statistics & Analytics**:
  - Average steps for period
  - Total steps for period
  - Goal achievement rate
- **Data Cleanup**: Remove old data (90+ days default)
- **Export Functionality**: Export data as dictionaries for JSON/CSV
- **Schema Management**: Automatic migration support

### BackgroundSyncManager (`BackgroundSyncManager.swift`)
- **Background Task Scheduling**: Register and handle BGAppRefreshTask
- **Automatic Sync**: 
  - Every 15 minutes when app is active
  - Background sync when app is in background
  - Real-time sync on HealthKit data updates
- **Achievement Checking**: Automatically check and award achievements
- **Local Notifications**: Send notifications for achievements
- **Sync Status**: Track last sync time and status
- **Toggle Control**: Enable/disable background sync
- **Force Sync**: Manual sync trigger

### HealthViewModel (`HealthViewModel.swift`)
- **ObservableObject**: Manages app-wide state
- **Published Properties**:
  - Current steps, heart rate, energy, sleep
  - Daily and weekly goals
  - Progress percentages
  - Authorization status
  - Achievements
  - Weekly statistics
- **Reactive Bindings**: Combine framework for reactive updates
- **Data Synchronization**: Coordinate between HealthKit and Realm
- **Achievement Management**: Check and award achievements
- **Goal Management**: Update daily and weekly goals
- **Real-time Updates**: Timer-based updates every 30 seconds

## Setup Instructions

### Prerequisites
- Xcode 15.0 or later
- iOS 17.0 or later
- Apple Developer Account (for HealthKit entitlements)

### Installation
1. Clone or download the project files
2. Open `HealthKitDemo.xcodeproj` in Xcode
3. Add your development team in project settings (Signing & Capabilities)
4. RealmSwift dependency will auto-resolve via Swift Package Manager
5. Build and run on a **physical iOS device** (HealthKit requires real device, not simulator)

### HealthKit Setup
1. **Enable HealthKit Capability**:
   - Open project in Xcode
   - Select project target → Signing & Capabilities
   - Click "+ Capability" → Add "HealthKit"
   - The `HealthKitDemo.entitlements` file is already configured

2. **Configure Background Modes**:
   - In Signing & Capabilities, add "Background Modes"
   - Enable: "Background fetch" and "Background processing"
   - Already configured in `Info.plist`

3. **Background Task Identifier**:
   - Add to `Info.plist` → `BGTaskSchedulerPermittedIdentifiers`:
     - `com.prodev.app.HealthKitDemo.backgroundSync`
   - Already configured in the project

4. **Privacy Descriptions** (if needed):
   - Add NSHealthShareUsageDescription to Info.plist
   - Add NSHealthUpdateUsageDescription to Info.plist

### Realm Database Setup
The app automatically configures Realm database with:
- **Schema Version**: 1 (configurable in `RealmManager.swift`)
- **Models**: 
  - `HealthDataEntry`: Daily health metrics
  - `DailyGoal`: Daily step and energy goals
  - `WeeklyProgress`: Weekly progress tracking
  - `Achievement`: Achievement records
- **Automatic Migration**: Handles schema changes automatically
- **Local Storage**: Database stored in app's documents directory

## Usage

### First Launch
1. Grant HealthKit permissions when prompted
2. Allow background app refresh for automatic sync
3. Set your daily and weekly step goals
4. Start tracking your health data

### Daily Use
- View real-time step count on dashboard
- Monitor progress toward daily goals
- Check weekly statistics and trends
- Earn achievements for milestones
- Manually add steps when needed

### Background Sync
- **Automatic Sync**: Every 15 minutes when app is active
- **Background Tasks**: BGAppRefreshTask for background updates
- **Real-time Updates**: Observer queries for instant HealthKit updates
- **Foreground Sync**: Timer-based updates every 30 seconds
- **Achievement Notifications**: Automatic checking and notification
- **Sync Status**: Track last sync time and sync health
- **Toggle Control**: Enable/disable background sync in settings

## Data Models

### Realm Models

#### HealthDataEntry
```swift
class HealthDataEntry: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var date = Date()
    @Persisted var steps: Int = 0
    @Persisted var heartRate: Double = 0.0
    @Persisted var activeEnergy: Double = 0.0
    @Persisted var sleepHours: Double = 0.0
    @Persisted var deviceName: String = ""
    @Persisted var syncedFromHealthKit: Bool = false
}
```

#### DailyGoal
```swift
class DailyGoal: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var date = Date()
    @Persisted var stepGoal: Int = 10000
    @Persisted var activeEnergyGoal: Double = 400.0
    @Persisted var achieved: Bool = false
}
```

#### WeeklyProgress
```swift
class WeeklyProgress: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var weekStartDate = Date()
    @Persisted var totalSteps: Int = 0
    @Persisted var weeklyGoal: Int = 70000
    @Persisted var daysCompleted: Int = 0
    @Persisted var averageSteps: Double = 0.0
}
```

#### Achievement
```swift
class Achievement: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var title: String = ""
    @Persisted var achievementDescription: String = ""
    @Persisted var dateEarned = Date()
    @Persisted var iconName: String = ""
    @Persisted var category: String = ""
}
```

### Data Transfer Objects

#### HealthMetrics
Struct for transferring health data from HealthKit:
- Steps, Heart Rate, Active Energy, Sleep Hours
- Date and Device Name

#### DailyStats
Struct for daily statistics display:
- Date, Steps, Heart Rate, Active Energy, Sleep Hours
- Goal Achievement status, Progress Percentage

### Achievement System
- **Daily Goal Achieved**: Reached 10,000 steps in a day
- **Weekly Goal Achieved**: Completed 70,000 steps in a week
- **Step Master**: Walked 15,000+ steps in a single day
- **Week Streak**: Reached daily goal for 7 consecutive days
- **Categories**: Daily, Weekly, Milestone, Consistency
- **Notifications**: Local notifications when achievements are earned

## Privacy & Security

### Data Protection
- All health data stored locally using Realm
- No cloud synchronization or external sharing
- Encrypted local database
- User-controlled data export

### Permissions
- Granular HealthKit permissions
- Real-time permission status monitoring
- Easy permission management interface
- Privacy-first approach

## Customization

### Goals & Targets
- **Daily Step Goal**: Configurable (default: 10,000 steps)
- **Weekly Step Goal**: Adjustable (default: 70,000 steps)
- **Active Energy Goal**: Customizable (default: 400 kcal)
- **Achievement Thresholds**: Built-in milestone system
- **Progress Tracking**: Real-time progress calculation

### UI Components
- **Progress Rings**: Circular progress indicators with customizable colors
- **Progress Bars**: Linear progress bars for multiple metrics
- **Stats Cards**: Grid-based statistics display
- **Achievement Cards**: Visual achievement representation
- **Tab Navigation**: 4-tab interface (Dashboard, Steps, Progress, Settings)
- **Adaptive Colors**: System color schemes with metric-specific colors
- **SF Symbols**: Native iOS iconography throughout

### View Features
- **Dashboard**: Comprehensive overview with quick actions
- **Step Counter**: Dedicated step tracking view
- **Weekly Progress**: 7-day progress visualization
- **Settings**: Complete permissions and data management
- **Data Export**: Export health data in multiple formats
- **Goal Settings**: Configure daily and weekly goals
- **Manual Entry**: Add steps manually when needed

## Troubleshooting

### Common Issues
1. **HealthKit not working**: Ensure you're testing on a physical device
2. **Permissions denied**: Check Health app settings and re-authorize
3. **Background sync failing**: Verify background app refresh is enabled
4. **Data not syncing**: Check HealthKit permissions and device connections

### Debug Tips
- **Xcode Console**: Check for HealthKit error messages and sync status
- **Realm Browser**: Use Realm Studio to inspect database contents
- **Background Tasks**: Monitor BGTaskScheduler execution in Xcode
- **Entitlements**: Verify HealthKit and background modes are enabled
- **Permissions**: Check Health app for permission status
- **Device Testing**: Always test on physical device (simulator doesn't support HealthKit)
- **Background Refresh**: Ensure "Background App Refresh" is enabled in iOS Settings
- **Notification Permissions**: Verify notification permissions are granted

### Common Error Messages
- `HealthKitError.healthDataNotAvailable`: Device doesn't support HealthKit
- `HealthKitError.invalidType`: Invalid health data type requested
- `HealthKitError.authorizationDenied`: User denied HealthKit permissions
- `HealthKitError.dataNotFound`: No health data available for query

## Requirements

### System Requirements
- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+
- Physical iOS device (for HealthKit)

### Dependencies
- **SwiftUI**: Modern declarative UI framework
- **HealthKit**: Apple's health data framework
- **RealmSwift**: Local database (via Swift Package Manager)
  - Realm Core: 14.14.0
  - Realm Swift: Latest from master branch
- **BackgroundTasks**: Background task scheduling
- **UserNotifications**: Local notification support
- **Combine**: Reactive programming framework
- **Foundation**: Core iOS framework

### Swift Package Dependencies
- `realm-swift` (from GitHub)
  - Branch: master
  - Includes realm-core 14.14.0

## License

This project is provided as a demo/educational resource. Please ensure you comply with Apple's HealthKit guidelines and privacy requirements when using this code in production applications.

## Support

For questions or issues:
1. Check the troubleshooting section
2. Review Apple's HealthKit documentation
3. Consult Realm Swift documentation
4. Test on physical devices only

## Project Structure Details

### App Entry Point
- `HealthKitDemoApp.swift`: Main app struct with `@main` attribute
  - Initializes `HealthViewModel` as `@StateObject`
  - Registers background tasks on app launch
  - Sets up environment object for views

### View Hierarchy
1. **ContentView**: Tab-based navigation container
2. **DashboardView**: Main dashboard with stats and quick actions
3. **StepCounterView**: Dedicated step tracking interface
4. **WeeklyProgressView**: Weekly analytics and charts
5. **PermissionsView**: Settings, permissions, and data management

### Manager Responsibilities
- **HealthKitManager**: All HealthKit interactions (singleton)
- **RealmManager**: All database operations (singleton)
- **BackgroundSyncManager**: Background sync orchestration (singleton)

### Utility Classes
- **Enums.swift**: 
  - `HealthKitError`: Error handling
  - `TrendDirection`: Data trend indicators
  - `TimeRange`: Time period selections
  - `HealthMetric`: Health metric types
  - `ExportFormat`: Data export formats
  - `PermissionStatus`: Permission states
- **Helpers.swift**: Utility functions and extensions

## Development Notes

### Async/Await Pattern
The project uses modern Swift concurrency:
- All HealthKit queries use `async/await`
- Realm operations are wrapped in async contexts
- Background tasks use `Task` for concurrent execution

### Combine Framework
- Reactive bindings in `HealthViewModel`
- Published properties for UI updates
- Timer-based real-time updates

### Background Task Identifier
- Identifier: `com.prodev.app.HealthKitDemo.backgroundSync`
- Must be registered in `Info.plist` under `BGTaskSchedulerPermittedIdentifiers`
- Already configured in the project

### HealthKit Entitlements
The app requires:
- HealthKit capability
- HealthKit background delivery
- Health records access (optional)
- Recalibrate estimates (optional)

---

**Note**: This is a complete, production-ready HealthKit integration demo. All features are fully implemented and ready for use. Remember to test thoroughly on physical devices and follow Apple's App Store guidelines for health apps. The app follows Apple's Human Interface Guidelines and implements proper privacy practices for health data.
