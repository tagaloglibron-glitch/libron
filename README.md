# 🚛 Enhanced QBX Trucker Job - Modern Edition

A completely redesigned and enhanced trucker job resource for QBX Framework with a modern NUI interface, improved performance, and comprehensive bug fixes.

## ✨ Features

### 🎨 Modern NUI Interface
- **Responsive Dashboard**: Beautiful dashboard with real-time statistics
- **Interactive Vehicle Fleet**: Browse and rent vehicles with detailed specifications
- **Live Job Tracking**: Monitor active deliveries with progress indicators
- **Performance Analytics**: Comprehensive statistics and performance charts
- **Settings Panel**: Customizable user preferences and controls

### 🚚 Enhanced Vehicle System
- **Smart Rental System**: Deposit-based vehicle rental with anti-abuse protection
- **Automatic Return**: Vehicles automatically return to depot when abandoned
- **Multiple Vehicle Types**: Support for various truck models with different capacities
- **Real-time Tracking**: Track vehicle status and location

### 📦 Improved Delivery System
- **Dynamic Location Assignment**: Smart algorithm for delivery location selection
- **Mixed Delivery Types**: Both store deliveries (3 boxes) and house deliveries (1 box)
- **Progress Tracking**: Real-time delivery progress with visual indicators
- **Timeout Protection**: Automatic box cleanup to prevent exploits

### 🎯 Performance Optimizations
- **Memory Management**: Proper cleanup of entities, blips, and zones
- **Efficient Callbacks**: Optimized server-client communication
- **Error Handling**: Comprehensive error handling and fallback systems
- **Debug System**: Advanced debugging tools for troubleshooting

## 🔧 Installation

1. **Download the resource** and place it in your `resources` folder
2. **Add to server.cfg**:
   ```
   ensure qbx_truckerjob
   ```
3. **Dependencies**: Ensure you have the required dependencies:
   - `qbx_core`
   - `ox_lib`
   - `ox_target`

## 🎮 How to Use

### For Players
1. **Find the Job Location**: Look for the trucker depot on the map
2. **Interact with NPCs**: 
   - Talk to the **Manager NPC** to access the job interface
   - Visit the **Rental NPC** to rent/return vehicles
3. **Rent a Vehicle**: Choose from available trucks and pay the deposit
4. **Start Deliveries**: Follow GPS to pickup boxes from your truck
5. **Make Deliveries**: Deliver boxes to stores (3 boxes) or houses (1 box)
6. **Get Paid**: Return to collect your earnings

### For Administrators
- Use `/truckerdebug` to view detailed debug information
- Use `/truckercheckloc <index>` to check specific delivery locations
- Monitor server console for detailed logging

## 🔧 Configuration

### Shared Config (`config/shared.lua`)
- **Vehicle Models**: Configure available truck models
- **Delivery Locations**: Set up stores and house delivery points
- **Animations**: Customize grab and delivery animations
- **Timing**: Configure grab times, delivery times, and timeouts

### Client Config (`config/client.lua`)
- **UI Settings**: Theme, animations, and notification preferences
- **Key Bindings**: Customize interaction keys
- **Performance**: Render distances and update intervals

### Server Config (`config/server.lua`)
- **Payment System**: Base pay, bonuses, and tax rates
- **Job Settings**: Delivery limits and requirements
- **Anti-cheat**: Distance checks and validation settings

## 🐛 Bug Fixes

### Major Issues Resolved
1. **Delivery Location Assignment**: Fixed pool-based location assignment system
2. **NPC Spawning**: Resolved NPC creation and cleanup issues
3. **Vehicle System**: Fixed vehicle spawning, tracking, and cleanup
4. **Memory Leaks**: Implemented proper entity and resource cleanup
5. **NUI Communication**: Enhanced callback system with error handling
6. **Progress Tracking**: Fixed delivery progress and statistics

### Performance Improvements
1. **Optimized Callbacks**: Reduced server-client communication overhead
2. **Smart Cleanup**: Automatic cleanup of abandoned vehicles and entities
3. **Efficient Blip Management**: Proper blip creation and removal
4. **Resource Management**: Improved memory usage and garbage collection

## 🎨 NUI Enhancements

### Visual Improvements
- **Modern Design**: Clean, professional interface with smooth animations
- **Responsive Layout**: Works on different screen sizes
- **Interactive Elements**: Hover effects, transitions, and visual feedback
- **Color Coding**: Intuitive color scheme for different states and actions

### Functional Enhancements
- **Real-time Updates**: Live data updates without page refresh
- **Search & Filter**: Find vehicles and information quickly
- **Progress Indicators**: Visual progress bars and completion status
- **Notification System**: In-app notifications for all actions

### Accessibility Features
- **Keyboard Navigation**: Full keyboard support with ESC to close
- **Screen Reader Support**: Proper ARIA labels and semantic HTML
- **High Contrast**: Clear visual hierarchy and readable fonts

## 🔍 Debugging

### Debug Commands
- `/truckerdebug` - Show comprehensive debug information
- `/truckercheckloc <index>` - Check specific delivery location
- `/truckernui` - Force open the NUI interface

### Console Logging
The resource provides detailed logging for:
- Vehicle spawning and cleanup
- Delivery assignments and completions
- Payment calculations
- Error conditions and warnings

## 📊 Statistics Tracking

### Player Statistics
- **Boxes Delivered**: Total packages delivered
- **Total Earnings**: Gross earnings from deliveries
- **Time Worked**: Active working hours
- **Trips Completed**: Number of successful delivery runs

### Performance Metrics
- **Completion Rate**: Percentage of successful deliveries
- **Average Earnings**: Earnings per hour/delivery
- **Efficiency Rating**: Performance-based scoring

## 🛠️ Customization

### Adding New Vehicles
```lua
-- In config/shared.lua
vehicles = {
    [`your_truck_model`] = "Your Truck Name",
    -- Add truck door configuration
}

truckDoors = {
    [`your_truck_model`] = {2, 3}, -- Door IDs
}
```

### Adding New Delivery Locations
```lua
-- In config/shared.lua
deliveries = {
    stores = {
        {
            label = "Your Store Name",
            coords = vector3(x, y, z),
            rotation = 0.0,
            npcModel = "mp_m_shopkeep_01"
        }
    }
}
```

## 🤝 Support

### Common Issues
1. **NUI Not Opening**: Check console for JavaScript errors
2. **Vehicle Not Spawning**: Verify spawn location coordinates
3. **Deliveries Not Working**: Check delivery location configurations
4. **Payment Issues**: Verify QBX money functions

### Getting Help
- Check server console for error messages
- Use debug commands to troubleshoot issues
- Verify all dependencies are properly installed
- Ensure proper configuration syntax

## 📝 Changelog

### Version 2.0.0
- Complete code rewrite and modernization
- New responsive NUI interface
- Enhanced vehicle rental system
- Improved delivery mechanics
- Performance optimizations
- Comprehensive bug fixes
- Advanced debugging tools

### Key Improvements
- 🔧 Fixed all major bugs and memory leaks
- 🎨 Modern, responsive NUI interface
- ⚡ Significant performance improvements
- 🛡️ Enhanced anti-cheat and validation
- 📊 Comprehensive statistics tracking
- 🎯 Better user experience and workflow

## 📄 License

This enhanced version builds upon the original QBX Trucker Job resource with significant improvements and modernization. All enhancements are provided as-is for community use.

---

**Enjoy the enhanced trucker job experience! 🚛✨**