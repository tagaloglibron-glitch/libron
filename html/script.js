// ============================================================================
// ENHANCED MODERN DELIVERY SERVICES UI - JAVASCRIPT (FIXED F6 VERSION)
// ============================================================================

// Global State Management
const AppState = {
    currentTab: 'dashboard',
    jobActive: false,
    selectedVehicle: null,
    permissions: {
        canRentVehicle: false,
        canReturnVehicle: false,
        fromNPC: false
    },
    playerData: {
        money: 0,
        completedDeliveries: 0,
        totalDeliveries: 0,
        stats: {
            totalBoxes: 0,
            totalEarned: 0,
            totalTime: 0,
            totalTrips: 0
        }
    },
    currentLocation: {},
    vehicles: [],
    settings: {
        gpsRoute: true,
        soundEffects: true,
        autoAccept: false,
        deliveryNotifications: true,
        uiAnimations: true,
        notificationPosition: 'top-right'
    }
};

// Utility Functions
const Utils = {
    formatMoney: (amount) => {
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0
        }).format(amount || 0);
    },

    formatTime: (hours) => {
        if (hours < 1) return `${Math.round(hours * 60)}m`;
        return `${Math.round(hours)}h`;
    },

    formatNumber: (num) => {
        return new Intl.NumberFormat('en-US').format(num || 0);
    },

    playSound: (type) => {
        if (!AppState.settings.soundEffects) return;
        
        // Sound effects would be implemented here
        console.log(`Playing ${type} sound`);
    },

    debounce: (func, wait) => {
        let timeout;
        return function executedFunction(...args) {
            const later = () => {
                clearTimeout(timeout);
                func(...args);
            };
            clearTimeout(timeout);
            timeout = setTimeout(later, wait);
        };
    },

    animateNumber: (element, start, end, duration = 1000) => {
        if (!AppState.settings.uiAnimations) {
            element.textContent = end;
            return;
        }

        const startTime = performance.now();
        const animate = (currentTime) => {
            const elapsed = currentTime - startTime;
            const progress = Math.min(elapsed / duration, 1);
            
            const current = Math.floor(start + (end - start) * progress);
            element.textContent = current;
            
            if (progress < 1) {
                requestAnimationFrame(animate);
            }
        };
        requestAnimationFrame(animate);
    }
};

// NUI Event Handlers
window.addEventListener('message', function(event) {
    try {
        console.log('[TruckerJob JS] Received NUI message:', event.data);
        
        if (!event.data) {
            console.error('[TruckerJob JS ERROR] No data in message');
            return;
        }
        
        const { action, data } = event.data;
        
        if (!action) {
            console.error('[TruckerJob JS ERROR] No action in message data');
            return;
        }
        
        console.log('[TruckerJob JS] Processing action:', action, 'with data:', data);
        
        switch(action) {
            case 'openNUI':
                console.log('[TruckerJob JS] Opening NUI...');
                openNUI(data);
                break;
            case 'closeNUI':
                console.log('[TruckerJob JS] Closing NUI...');
                closeNUI();
                break;
            case 'updateJobStatus':
                console.log('[TruckerJob JS] Updating job status...');
                updateJobStatus(data);
                break;
            case 'updatePlayerData':
                console.log('[TruckerJob JS] Updating player data...');
                updatePlayerData(data);
                break;
            case 'updateDeliveryProgress':
                console.log('[TruckerJob JS] Updating delivery progress...');
                updateDeliveryProgress(data);
                break;
            case 'updateStats':
                console.log('[TruckerJob JS] Updating stats...');
                updateStats(data);
                break;
            case 'updatePermissions':
                console.log('[TruckerJob JS] Updating permissions...');
                updatePermissions(data);
                break;
            case 'showNotification':
                console.log('[TruckerJob JS] Showing notification...');
                showNotification(data.message, data.type, data.duration);
                break;
            case 'updateVehicles':
                console.log('[TruckerJob JS] Updating vehicles...');
                updateVehicles(data);
                break;
            default:
                console.warn('[TruckerJob JS] Unknown NUI action:', action);
        }
    } catch (error) {
        console.error('[TruckerJob JS ERROR] Error processing NUI message:', error);
        console.error('[TruckerJob JS ERROR] Event data was:', event.data);
    }
});

// ESC key handler
document.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') {
        if (document.getElementById('vehicle-modal').classList.contains('hidden')) {
            closeNUI();
        } else {
            closeVehicleModal();
        }
    }
});

// Core NUI Functions
function openNUI(data = {}) {
    try {
        console.log('[TruckerJob JS] Starting openNUI function with data:', data);
        
        // Check if container exists
        const container = document.getElementById('main-container');
        if (!container) {
            console.error('[TruckerJob JS ERROR] main-container element not found!');
            return;
        }
        
        console.log('[TruckerJob JS] Container found, showing...');
        container.classList.remove('hidden');
        
        // Update state with error checking
        console.log('[TruckerJob JS] Updating app state...');
        
        if (data.permissions) {
            console.log('[TruckerJob JS] Updating permissions:', data.permissions);
            AppState.permissions = { ...AppState.permissions, ...data.permissions };
        }
        
        if (data.playerData) {
            console.log('[TruckerJob JS] Updating player data:', data.playerData);
            AppState.playerData = { ...AppState.playerData, ...data.playerData };
        }
        
        if (data.vehicles) {
            console.log('[TruckerJob JS] Updating vehicles:', data.vehicles.length, 'vehicles');
            AppState.vehicles = data.vehicles;
        }
        
        if (data.jobStatus) {
            console.log('[TruckerJob JS] Updating job status:', data.jobStatus);
            AppState.jobActive = data.jobStatus.active || false;
            AppState.currentLocation = data.jobStatus.currentLocation || {};
        }
        
        // Initialize UI with error handling
        console.log('[TruckerJob JS] Initializing UI components...');
        
        try {
            updatePermissionUI();
            console.log('[TruckerJob JS] Permission UI updated');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to update permission UI:', error);
        }
        
        try {
            updatePlayerDataDisplay();
            console.log('[TruckerJob JS] Player data display updated');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to update player data display:', error);
        }
        
        try {
            loadVehicles(AppState.vehicles);
            console.log('[TruckerJob JS] Vehicles loaded');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to load vehicles:', error);
        }
        
        try {
            updateJobStatusDisplay();
            console.log('[TruckerJob JS] Job status display updated');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to update job status display:', error);
        }
        
        try {
            loadSettings();
            console.log('[TruckerJob JS] Settings loaded');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to load settings:', error);
        }
        
        // Show dashboard by default
        console.log('[TruckerJob JS] Showing dashboard tab...');
        try {
            showTab('dashboard');
            console.log('[TruckerJob JS] Dashboard tab shown');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to show dashboard tab:', error);
        }
        
        // Play sound
        try {
            Utils.playSound('open');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to play sound:', error);
        }
        
        console.log('[TruckerJob JS] ✅ NUI opened successfully');
        
    } catch (error) {
        console.error('[TruckerJob JS ERROR] Critical error in openNUI:', error);
        console.error('[TruckerJob JS ERROR] Data was:', data);
        
        // Try to show error message to user
        try {
            alert('NUI Error: ' + error.message + '. Check console for details.');
        } catch (alertError) {
            console.error('[TruckerJob JS ERROR] Could not show error alert:', alertError);
        }
    }
}

function closeNUI() {
    const container = document.getElementById('main-container');
    container.classList.add('hidden');
    
    closeVehicleModal();
    
    // Send close event to Lua
    sendNUIMessage('closeNUI', {});
    
    Utils.playSound('close');
}

// Permission Management - FIXED FOR F6 USAGE
function updatePermissions(permissions) {
    AppState.permissions = { ...AppState.permissions, ...permissions };
    updatePermissionUI();
}

function updatePermissionUI() {
    const elements = {
        npcWarning: document.getElementById('npc-warning'),
        confirmRentalBtn: document.getElementById('confirm-rental-btn'),
        npcRentalWarning: document.getElementById('npc-rental-warning'),
        returnVehicleBtn: document.getElementById('job-return-btn'),
        settingsReturnBtn: document.getElementById('settings-return-btn'),
        collectPayBtn: document.getElementById('collect-pay-btn'),
        jobCollectBtn: document.getElementById('job-collect-btn'),
        settingsPaycheckBtn: document.getElementById('settings-paycheck-btn')
    };
    
    // REMOVED NPC RESTRICTIONS - F6 should work for all actions
    if (elements.npcWarning) {
        elements.npcWarning.classList.add('hidden'); // Always hide NPC warning for F6
    }
    
    if (elements.npcRentalWarning) {
        elements.npcRentalWarning.classList.add('hidden'); // Always hide NPC warning for F6
    }
    
    // Enable/disable buttons based on job status, not NPC permissions
    const rentalButtons = [elements.confirmRentalBtn];
    const returnButtons = [elements.returnVehicleBtn, elements.settingsReturnBtn];
    const collectButtons = [elements.collectPayBtn, elements.jobCollectBtn, elements.settingsPaycheckBtn];
    
    // Vehicle rental - only disable if job is already active
    rentalButtons.forEach(btn => {
        if (btn) {
            btn.disabled = AppState.jobActive;
            btn.style.opacity = btn.disabled ? '0.5' : '1';
        }
    });
    
    // Vehicle return - enable if job is active
    returnButtons.forEach(btn => {
        if (btn) {
            btn.disabled = !AppState.jobActive;
            btn.style.opacity = btn.disabled ? '0.5' : '1';
        }
    });
    
    // Paycheck collection - enable if job is active
    collectButtons.forEach(btn => {
        if (btn) {
            btn.disabled = !AppState.jobActive;
            btn.style.opacity = btn.disabled ? '0.5' : '1';
        }
    });
}

// Tab Management
function showTab(tabName) {
    console.log('Switching to tab:', tabName);
    
    // Remove active class from all tabs and buttons
    document.querySelectorAll('.tab-content').forEach(tab => {
        tab.classList.remove('active');
    });
    
    document.querySelectorAll('.nav-btn').forEach(btn => {
        btn.classList.remove('active');
    });
    
    // Show selected tab and mark button as active
    const targetTab = document.getElementById(`${tabName}-tab`);
    const targetButton = document.querySelector(`[data-tab="${tabName}"]`);
    
    if (targetTab) targetTab.classList.add('active');
    if (targetButton) targetButton.classList.add('active');
    
    AppState.currentTab = tabName;
    
    // Load tab-specific data
    switch(tabName) {
        case 'dashboard':
            updateDashboard();
            break;
        case 'vehicles':
            loadVehicles();
            break;
        case 'jobs':
            updateJobsTab();
            break;
        case 'stats':
            loadStatistics();
            break;
        case 'settings':
            loadSettings();
            break;
    }
    
    Utils.playSound('tab');
}

// Dashboard Management
function updateDashboard() {
    const elements = {
        statusIndicator: document.getElementById('job-status-indicator'),
        statusText: document.getElementById('status-text'),
        dashboardCompleted: document.getElementById('dashboard-completed'),
        dashboardTotal: document.getElementById('dashboard-total'),
        dashboardProgress: document.getElementById('dashboard-progress'),
        dashboardProgressText: document.getElementById('dashboard-progress-text'),
        startJobBtn: document.getElementById('start-job-btn'),
        collectPayBtn: document.getElementById('collect-pay-btn'),
        currentDeliveryCard: document.getElementById('current-delivery-card'),
        currentLocationName: document.getElementById('current-location-name'),
        currentBoxesRequired: document.getElementById('current-boxes-required'),
        currentBoxesDelivered: document.getElementById('current-boxes-delivered'),
        currentDeliveryProgress: document.getElementById('current-delivery-progress'),
        quickBoxes: document.getElementById('quick-boxes'),
        quickEarned: document.getElementById('quick-earned'),
        quickTrips: document.getElementById('quick-trips'),
        quickTime: document.getElementById('quick-time')
    };
    
    // Update job status
    if (elements.statusIndicator && elements.statusText) {
        if (AppState.jobActive) {
            elements.statusIndicator.classList.add('active');
            elements.statusText.textContent = 'Active';
            elements.startJobBtn?.classList.add('hidden');
            elements.collectPayBtn?.classList.remove('hidden');
        } else {
            elements.statusIndicator.classList.remove('active');
            elements.statusText.textContent = 'Inactive';
            elements.startJobBtn?.classList.remove('hidden');
            elements.collectPayBtn?.classList.add('hidden');
        }
    }
    
    // Update progress
    const completed = AppState.playerData.completedDeliveries || 0;
    const total = AppState.playerData.totalDeliveries || 0;
    const progress = total > 0 ? (completed / total) * 100 : 0;
    
    if (elements.dashboardCompleted) {
        Utils.animateNumber(elements.dashboardCompleted, 
            parseInt(elements.dashboardCompleted.textContent) || 0, completed);
    }
    
    if (elements.dashboardTotal) {
        Utils.animateNumber(elements.dashboardTotal,
            parseInt(elements.dashboardTotal.textContent) || 0, total);
    }
    
    if (elements.dashboardProgress) {
        elements.dashboardProgress.style.width = `${progress}%`;
    }
    
    if (elements.dashboardProgressText) {
        elements.dashboardProgressText.textContent = `${Math.round(progress)}%`;
    }
    
    // Update current delivery
    if (AppState.jobActive && AppState.currentLocation.storeLabel) {
        elements.currentDeliveryCard?.classList.remove('hidden');
        
        if (elements.currentLocationName) {
            elements.currentLocationName.textContent = AppState.currentLocation.storeLabel;
        }
        
        if (elements.currentBoxesRequired) {
            elements.currentBoxesRequired.textContent = AppState.currentLocation.dropCount || 0;
        }
        
        if (elements.currentBoxesDelivered) {
            elements.currentBoxesDelivered.textContent = AppState.currentLocation.currentCount || 0;
        }
        
        if (elements.currentDeliveryProgress) {
            const deliveryProgress = AppState.currentLocation.dropCount > 0 ? 
                (AppState.currentLocation.currentCount / AppState.currentLocation.dropCount) * 100 : 0;
            elements.currentDeliveryProgress.style.width = `${deliveryProgress}%`;
        }
    } else {
        elements.currentDeliveryCard?.classList.add('hidden');
    }
    
    // Update quick stats
    const stats = AppState.playerData.stats;
    if (elements.quickBoxes) {
        Utils.animateNumber(elements.quickBoxes,
            parseInt(elements.quickBoxes.textContent) || 0, stats.totalBoxes || 0);
    }
    
    if (elements.quickEarned) {
        elements.quickEarned.textContent = Utils.formatMoney(stats.totalEarned || 0);
    }
    
    if (elements.quickTrips) {
        Utils.animateNumber(elements.quickTrips,
            parseInt(elements.quickTrips.textContent) || 0, stats.totalTrips || 0);
    }
    
    if (elements.quickTime) {
        elements.quickTime.textContent = Utils.formatTime(stats.totalTime || 0);
    }
}

// Vehicle Management
function loadVehicles(vehicles = null) {
    const vehiclesList = document.getElementById('vehicles-list');
    if (!vehiclesList) return;
    
    if (!vehicles) {
        vehicles = AppState.vehicles;
        if (vehicles.length === 0) {
            sendNUIMessage('getVehicles', {});
            return;
        }
    }
    
    vehiclesList.innerHTML = '';
    
    if (vehicles.length === 0) {
        vehiclesList.innerHTML = `
            <div class="no-vehicles">
                <i class="fas fa-truck"></i>
                <h3>No Vehicles Available</h3>
                <p>Please contact an administrator</p>
            </div>
        `;
        return;
    }
    
    vehicles.forEach(vehicle => {
        const vehicleCard = createVehicleCard(vehicle);
        vehiclesList.appendChild(vehicleCard);
    });
}

function createVehicleCard(vehicle) {
    const card = document.createElement('div');
    card.className = 'vehicle-card';
    
    // FIXED: Only disable if job is already active, not based on NPC permissions
    const isDisabled = AppState.jobActive;
    if (isDisabled) {
        card.classList.add('disabled');
    }
    
    card.innerHTML = `
        <div class="vehicle-image">
            <i class="fas fa-truck"></i>
        </div>
        <div class="vehicle-info">
            <h3>${vehicle.name || 'Unknown Vehicle'}</h3>
            <ul class="vehicle-features">
                <li><i class="fas fa-check"></i> ${vehicle.capacity || 'Medium'} Capacity</li>
                <li><i class="fas fa-check"></i> ${vehicle.efficiency || 'Good'} Fuel Efficiency</li>
                <li><i class="fas fa-check"></i> ${vehicle.durability || 'High'} Durability</li>
            </ul>
        </div>
        <div class="vehicle-price">
            <span class="price">${Utils.formatMoney(vehicle.price || 500)}</span>
            <button class="rent-btn ${isDisabled ? 'disabled' : ''}" 
                    ${isDisabled ? 'disabled' : ''}>
                <i class="fas fa-key"></i> 
                ${AppState.jobActive ? 'In Use' : 'Rent'}
            </button>
        </div>
    `;
    
    if (!isDisabled) {
        card.addEventListener('click', () => selectVehicle(vehicle));
    }
    
    return card;
}

function selectVehicle(vehicle) {
    if (AppState.jobActive) {
        showNotification('You already have a vehicle rented', 'warning');
        return;
    }
    
    AppState.selectedVehicle = vehicle;
    
    // Update modal content
    document.getElementById('modal-vehicle-name').textContent = vehicle.name || 'Unknown Vehicle';
    document.getElementById('modal-rental-cost').textContent = Utils.formatMoney(vehicle.price || 500);
    document.getElementById('modal-capacity').textContent = vehicle.capacity || 'Medium';
    document.getElementById('modal-efficiency').textContent = vehicle.efficiency || 'Good';
    document.getElementById('modal-durability').textContent = vehicle.durability || 'High';
    
    // FIXED: Hide NPC warning since F6 can rent vehicles
    const warning = document.getElementById('npc-rental-warning');
    if (warning) {
        warning.classList.add('hidden');
    }
    
    // Show modal
    document.getElementById('vehicle-modal').classList.remove('hidden');
    Utils.playSound('modal');
}

function confirmVehicleRental() {
    if (!AppState.selectedVehicle) return;
    
    showLoading(true, 'Processing rental...');
    
    sendNUIMessage('rentVehicle', {
        vehicleModel: AppState.selectedVehicle.model
    }).then(response => {
        showLoading(false);
        closeVehicleModal();
        
        if (response.status === 'ok') {
            showNotification('Vehicle rental successful!', 'success');
            Utils.playSound('success');
        } else {
            showNotification(response.message || 'Failed to rent vehicle', 'error');
            Utils.playSound('error');
        }
    }).catch(error => {
        showLoading(false);
        console.error('Rental error:', error);
        showNotification('Failed to rent vehicle', 'error');
        Utils.playSound('error');
    });
}

function closeVehicleModal() {
    document.getElementById('vehicle-modal').classList.add('hidden');
    AppState.selectedVehicle = null;
}

// Job Management
function updateJobsTab() {
    const elements = {
        noActiveJob: document.getElementById('no-active-job'),
        activeJobDisplay: document.getElementById('active-job-display'),
        jobsCompleted: document.getElementById('jobs-completed'),
        jobsTotal: document.getElementById('jobs-total'),
        jobsProgress: document.getElementById('jobs-progress'),
        jobLocationName: document.getElementById('job-location-name'),
        jobLocationType: document.getElementById('job-location-type'),
        jobBoxesCurrent: document.getElementById('job-boxes-current'),
        jobBoxesTotal: document.getElementById('job-boxes-total'),
        jobProgressPercent: document.getElementById('job-progress-percent'),
        jobDeliveryProgress: document.getElementById('job-delivery-progress')
    };
    
    // Update summary
    const completed = AppState.playerData.completedDeliveries || 0;
    const total = AppState.playerData.totalDeliveries || 0;
    const overallProgress = total > 0 ? Math.round((completed / total) * 100) : 0;
    
    if (elements.jobsCompleted) {
        Utils.animateNumber(elements.jobsCompleted,
            parseInt(elements.jobsCompleted.textContent) || 0, completed);
    }
    
    if (elements.jobsTotal) {
        Utils.animateNumber(elements.jobsTotal,
            parseInt(elements.jobsTotal.textContent) || 0, total);
    }
    
    if (elements.jobsProgress) {
        elements.jobsProgress.textContent = `${overallProgress}%`;
    }
    
    // Show appropriate content
    if (AppState.jobActive && AppState.currentLocation.storeLabel) {
        elements.noActiveJob?.classList.add('hidden');
        elements.activeJobDisplay?.classList.remove('hidden');
        
        // Update current job details
        if (elements.jobLocationName) {
            elements.jobLocationName.textContent = AppState.currentLocation.storeLabel;
        }
        
        if (elements.jobLocationType) {
            elements.jobLocationType.textContent = 
                (AppState.currentLocation.type === 'house' ? 'House' : 'Store');
            elements.jobLocationType.className = 
                `type-badge ${AppState.currentLocation.type === 'house' ? 'house' : 'store'}`;
        }
        
        const currentBoxes = AppState.currentLocation.currentCount || 0;
        const totalBoxes = AppState.currentLocation.dropCount || 0;
        const deliveryProgress = totalBoxes > 0 ? (currentBoxes / totalBoxes) * 100 : 0;
        
        if (elements.jobBoxesCurrent) {
            elements.jobBoxesCurrent.textContent = currentBoxes;
        }
        
        if (elements.jobBoxesTotal) {
            elements.jobBoxesTotal.textContent = totalBoxes;
        }
        
        if (elements.jobProgressPercent) {
            elements.jobProgressPercent.textContent = `${Math.round(deliveryProgress)}%`;
        }
        
        if (elements.jobDeliveryProgress) {
            elements.jobDeliveryProgress.style.width = `${deliveryProgress}%`;
        }
    } else {
        elements.noActiveJob?.classList.remove('hidden');
        elements.activeJobDisplay?.classList.add('hidden');
    }
}

// Data Updates
function updateJobStatus(data) {
    console.log('Updating job status:', data);
    
    AppState.jobActive = data.active || false;
    AppState.currentLocation = data.currentLocation || {};
    AppState.playerData.completedDeliveries = data.completedDeliveries || 0;
    AppState.playerData.totalDeliveries = data.totalDeliveries || 0;
    
    updateJobStatusDisplay();
    updatePermissionUI();
    
    // Reload current tab
    if (AppState.currentTab === 'dashboard') {
        updateDashboard();
    } else if (AppState.currentTab === 'jobs') {
        updateJobsTab();
    }
}

function updateJobStatusDisplay() {
    // This function updates job status across all tabs
    updateDashboard();
    updateJobsTab();
    loadVehicles(); // Refresh vehicle availability
}

function updatePlayerData(data) {
    console.log('Updating player data:', data);
    
    AppState.playerData = { ...AppState.playerData, ...data };
    updatePlayerDataDisplay();
}

function updatePlayerDataDisplay() {
    const moneyElement = document.getElementById('player-money');
    if (moneyElement) {
        moneyElement.textContent = Utils.formatMoney(AppState.playerData.money);
    }
}

function updateDeliveryProgress(data) {
    console.log('Updating delivery progress:', data);
    
    if (data.currentLocation) {
        AppState.currentLocation = { ...AppState.currentLocation, ...data.currentLocation };
    }
    
    if (data.completedDeliveries !== undefined) {
        AppState.playerData.completedDeliveries = data.completedDeliveries;
    }
    
    if (data.totalDeliveries !== undefined) {
        AppState.playerData.totalDeliveries = data.totalDeliveries;
    }
    
    // Update displays
    updateDashboard();
    updateJobsTab();
}

function updateVehicles(vehicles) {
    console.log('Updating vehicles:', vehicles);
    AppState.vehicles = vehicles || [];
    
    if (AppState.currentTab === 'vehicles') {
        loadVehicles(AppState.vehicles);
    }
}

// Statistics Management
function loadStatistics() {
    sendNUIMessage('getStatistics', {});
}

function updateStats(stats) {
    console.log('Updating stats:', stats);
    
    AppState.playerData.stats = { ...AppState.playerData.stats, ...stats };
    
    const elements = {
        totalBoxes: document.getElementById('total-boxes'),
        totalEarned: document.getElementById('total-earned'),
        totalTime: document.getElementById('total-time'),
        totalTrips: document.getElementById('total-trips')
    };
    
    if (elements.totalBoxes) {
        Utils.animateNumber(elements.totalBoxes,
            parseInt(elements.totalBoxes.textContent) || 0, stats.totalBoxes || 0);
    }
    
    if (elements.totalEarned) {
        elements.totalEarned.textContent = Utils.formatMoney(stats.totalEarned || 0);
    }
    
    if (elements.totalTime) {
        elements.totalTime.textContent = Utils.formatTime(stats.totalTime || 0);
    }
    
    if (elements.totalTrips) {
        Utils.animateNumber(elements.totalTrips,
            parseInt(elements.totalTrips.textContent) || 0, stats.totalTrips || 0);
    }
    
    updatePerformanceChart(stats);
    updateDashboard(); // Update quick stats
}

function updatePerformanceChart(stats) {
    const canvas = document.getElementById('performance-chart');
    if (!canvas) return;
    
    const ctx = canvas.getContext('2d');
    canvas.width = canvas.offsetWidth;
    canvas.height = canvas.offsetHeight;
    
    // Clear canvas
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    
    // Simple bar chart implementation
    const data = [
        { label: 'Boxes', value: stats.totalBoxes || 0, color: '#3b82f6' },
        { label: 'Trips', value: stats.totalTrips || 0, color: '#10b981' },
        { label: 'Hours', value: Math.floor((stats.totalTime || 0) / 3600), color: '#f59e0b' }
    ];
    
    const maxValue = Math.max(...data.map(d => d.value)) || 1;
    const barWidth = (canvas.width - 60) / data.length;
    const barMaxHeight = canvas.height - 60;
    
    data.forEach((item, index) => {
        const x = 30 + index * barWidth + (barWidth * 0.1);
        const barHeight = (item.value / maxValue) * barMaxHeight;
        const y = canvas.height - 30 - barHeight;
        const actualBarWidth = barWidth * 0.8;
        
        // Draw bar with gradient
        const gradient = ctx.createLinearGradient(0, y, 0, y + barHeight);
        gradient.addColorStop(0, item.color);
        gradient.addColorStop(1, item.color + '80');
        
        ctx.fillStyle = gradient;
        ctx.fillRect(x, y, actualBarWidth, barHeight);
        
        // Draw value on top
        ctx.fillStyle = '#ffffff';
        ctx.font = '14px Inter';
        ctx.textAlign = 'center';
        ctx.fillText(item.value, x + actualBarWidth / 2, y - 10);
        
        // Draw label at bottom
        ctx.fillText(item.label, x + actualBarWidth / 2, canvas.height - 10);
    });
}

// Settings Management
function loadSettings() {
    // Load settings from localStorage
    const savedSettings = localStorage.getItem('trucker_settings');
    if (savedSettings) {
        AppState.settings = { ...AppState.settings, ...JSON.parse(savedSettings) };
    }
    
    // Update UI elements
    const settingElements = {
        'gps-route': AppState.settings.gpsRoute,
        'sound-effects': AppState.settings.soundEffects,
        'auto-accept': AppState.settings.autoAccept,
        'delivery-notifications': AppState.settings.deliveryNotifications,
        'ui-animations': AppState.settings.uiAnimations
    };
    
    Object.entries(settingElements).forEach(([id, value]) => {
        const element = document.getElementById(id);
        if (element && element.type === 'checkbox') {
            element.checked = value;
        }
    });
    
    const notificationPosition = document.getElementById('notification-position');
    if (notificationPosition) {
        notificationPosition.value = AppState.settings.notificationPosition;
    }
    
    // Add event listeners
    Object.keys(settingElements).forEach(id => {
        const element = document.getElementById(id);
        if (element) {
            element.addEventListener('change', saveSettings);
        }
    });
    
    if (notificationPosition) {
        notificationPosition.addEventListener('change', saveSettings);
    }
}

function saveSettings() {
    const newSettings = {
        gpsRoute: document.getElementById('gps-route')?.checked ?? AppState.settings.gpsRoute,
        soundEffects: document.getElementById('sound-effects')?.checked ?? AppState.settings.soundEffects,
        autoAccept: document.getElementById('auto-accept')?.checked ?? AppState.settings.autoAccept,
        deliveryNotifications: document.getElementById('delivery-notifications')?.checked ?? AppState.settings.deliveryNotifications,
        uiAnimations: document.getElementById('ui-animations')?.checked ?? AppState.settings.uiAnimations,
        notificationPosition: document.getElementById('notification-position')?.value ?? AppState.settings.notificationPosition
    };
    
    AppState.settings = newSettings;
    localStorage.setItem('trucker_settings', JSON.stringify(newSettings));
    
    sendNUIMessage('updateSettings', newSettings);
    
    showNotification('Settings saved successfully', 'success');
}

function resetSettings() {
    if (confirm('Are you sure you want to reset all settings to default?')) {
        localStorage.removeItem('trucker_settings');
        AppState.settings = {
            gpsRoute: true,
            soundEffects: true,
            autoAccept: false,
            deliveryNotifications: true,
            uiAnimations: true,
            notificationPosition: 'top-right'
        };
        loadSettings();
        showNotification('Settings reset to default', 'info');
    }
}

// Action Functions - FIXED FOR F6 USAGE
function returnVehicle() {
    if (!AppState.jobActive) {
        showNotification('No active job to return vehicle from!', 'error');
        return;
    }
    
    showLoading(true, 'Processing vehicle return...');
    
    sendNUIMessage('returnVehicle', {})
        .then(response => {
            showLoading(false);
            if (response.status === 'ok') {
                showNotification('Vehicle returned successfully!', 'success');
                Utils.playSound('success');
                showTab('dashboard');
            } else {
                showNotification(response.message || 'Failed to return vehicle', 'error');
                Utils.playSound('error');
            }
        })
        .catch(err => {
            showLoading(false);
            console.error('Return vehicle error:', err);
            showNotification('Failed to return vehicle', 'error');
            Utils.playSound('error');
        });
}

function collectPaycheck() {
    if (!AppState.jobActive) {
        showNotification('No active job to collect paycheck from!', 'error');
        return;
    }
    
    showLoading(true, 'Processing paycheck...');
    
    sendNUIMessage('collectPaycheck', {})
        .then(response => {
            showLoading(false);
            if (response.status === 'ok') {
                showNotification('Paycheck collected successfully!', 'success');
                Utils.playSound('success');
            } else {
                showNotification(response.message || 'Failed to collect paycheck', 'error');
                Utils.playSound('error');
            }
        })
        .catch(err => {
            showLoading(false);
            console.error('Collect paycheck error:', err);
            showNotification('Failed to collect paycheck', 'error');
            Utils.playSound('error');
        });
}

// Notification System
function showNotification(message, type = 'info', duration = 5000) {
    const container = document.getElementById('notification-container');
    if (!container) return;
    
    const notification = document.createElement('div');
    notification.className = `notification ${type}`;
    
    const icon = getNotificationIcon(type);
    notification.innerHTML = `
        <i class="${icon}"></i>
        <span>${message}</span>
        <button class="close-notification" onclick="this.parentElement.remove()">
            <i class="fas fa-times"></i>
        </button>
    `;
    
    container.appendChild(notification);
    
    // Trigger show animation
    setTimeout(() => {
        notification.classList.add('show');
    }, 10);
    
    // Auto remove
    setTimeout(() => {
        if (notification.parentElement) {
            notification.classList.remove('show');
            setTimeout(() => {
                if (notification.parentElement) {
                    notification.remove();
                }
            }, 300);
        }
    }, duration);
    
    Utils.playSound(type);
}

function getNotificationIcon(type) {
    const icons = {
        success: 'fas fa-check-circle',
        error: 'fas fa-exclamation-circle',
        warning: 'fas fa-exclamation-triangle',
        info: 'fas fa-info-circle'
    };
    return icons[type] || icons.info;
}

// Utility Functions
function showLoading(show, text = 'Loading...') {
    const overlay = document.getElementById('loading-overlay');
    const loadingText = document.getElementById('loading-text');
    
    if (show) {
        if (loadingText) loadingText.textContent = text;
        overlay.classList.remove('hidden');
    } else {
        overlay.classList.add('hidden');
    }
}

// Communication with Lua
function sendNUIMessage(action, data = {}) {
    return new Promise((resolve, reject) => {
        const timeout = setTimeout(() => {
            reject(new Error('NUI callback timeout'));
        }, 10000);
        
        fetch(`https://${GetParentResourceName()}/${action}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json; charset=UTF-8',
            },
            body: JSON.stringify(data)
        })
        .then(response => response.json())
        .then(result => {
            clearTimeout(timeout);
            resolve(result);
        })
        .catch(error => {
            clearTimeout(timeout);
            reject(error);
        });
    });
}

// Mock functions for development
function GetParentResourceName() {
    return 'qbx_truckerjob';
}

// Search functionality
const searchInput = document.getElementById('vehicle-search');
if (searchInput) {
    searchInput.addEventListener('input', Utils.debounce((e) => {
        const searchTerm = e.target.value.toLowerCase();
        const vehicleCards = document.querySelectorAll('.vehicle-card');
        
        vehicleCards.forEach(card => {
            const vehicleName = card.querySelector('h3')?.textContent.toLowerCase() || '';
            const shouldShow = vehicleName.includes(searchTerm);
            card.style.display = shouldShow ? 'block' : 'none';
        });
    }, 300));
}

// Initialize when DOM is loaded
document.addEventListener('DOMContentLoaded', function() {
    try {
        console.log('[TruckerJob JS] Enhanced Trucker Job NUI Initializing...');
        
        // Check for essential elements
        const essentialElements = [
            'main-container',
            'dashboard-tab',
            'vehicles-tab', 
            'jobs-tab',
            'stats-tab',
            'settings-tab'
        ];
        
        let missingElements = [];
        essentialElements.forEach(id => {
            if (!document.getElementById(id)) {
                missingElements.push(id);
            }
        });
        
        if (missingElements.length > 0) {
            console.error('[TruckerJob JS ERROR] Missing essential elements:', missingElements);
            alert('NUI Error: Missing HTML elements: ' + missingElements.join(', '));
            return;
        }
        
        console.log('[TruckerJob JS] All essential elements found');
        
        // Add click handlers for modal backdrop
        const vehicleModal = document.getElementById('vehicle-modal');
        if (vehicleModal) {
            vehicleModal.addEventListener('click', function(event) {
                if (event.target === this || event.target.classList.contains('modal-backdrop')) {
                    closeVehicleModal();
                }
            });
            console.log('[TruckerJob JS] Vehicle modal handlers added');
        } else {
            console.warn('[TruckerJob JS] Vehicle modal not found');
        }
        
        // Initialize settings
        try {
            loadSettings();
            console.log('[TruckerJob JS] Settings loaded');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to load settings:', error);
        }
        
        // Set initial tab
        try {
            showTab('dashboard');
            console.log('[TruckerJob JS] Dashboard tab set as default');
        } catch (error) {
            console.error('[TruckerJob JS ERROR] Failed to show dashboard tab:', error);
        }
        
        console.log('[TruckerJob JS] ✅ Enhanced Trucker Job NUI Initialized Successfully');
        
        // Send ready message to Lua
        if (typeof GetParentResourceName === 'function') {
            try {
                fetch(`https://${GetParentResourceName()}/nuiReady`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ ready: true })
                }).catch(() => {}); // Ignore errors for this
            } catch (error) {
                console.log('[TruckerJob JS] Could not send ready message (normal in browser)');
            }
        }
        
    } catch (error) {
        console.error('[TruckerJob JS ERROR] Critical error during initialization:', error);
        alert('Critical NUI Error: ' + error.message);
    }
});

// Export functions for global access
window.showTab = showTab;
window.selectVehicle = selectVehicle;
window.confirmVehicleRental = confirmVehicleRental;
window.closeVehicleModal = closeVehicleModal;
window.returnVehicle = returnVehicle;
window.collectPaycheck = collectPaycheck;
window.closeNUI = closeNUI;
window.resetSettings = resetSettings;