// 农事管理页面
import { 
  FarmActivity, 
  FarmActivityType, 
  FarmReminder,
  FarmActivityInfo,
  FarmReminderInfo,
  FarmActivityCreateRequest,
  FarmActivityUpdateRequest,
  FarmReminderCreateRequest,
  Pesticide,
  CostCalculation,
  AIRecommendation,
  AIRecommendRequest,
  AIRecommendedPesticide
} from '../../models/FarmModel';
import { Colors, FontSizes, Spacing, BusinessConstants, ActivityTypeConfig } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { DateUtils, NumberUtils } from '../../utils/CommonUtils';
import { ApiService, TreatmentFavoriteRequest, RecommendedPesticideRequest } from '../../services/ApiService';
import { ApiConfig } from '../../config/ApiConfig';
import { Toast, ToastType } from '../../components/common/Toast';
import { ReminderService } from '../../services/ReminderService';

// Tab项接口定义
interface TabItem {
  name: string;
  icon: string;
}

@Component
export struct FarmManagement {
  @State currentTab: number = 0; // 0: 活动记录, 1: 日历视图, 2: 成本管理
  @State farmActivities: FarmActivityInfo[] = [];
  @State reminders: FarmReminderInfo[] = [];
  @State showAddDialog: boolean = false;
  @State showEditDialog: boolean = false;
  @State showAddReminderDialog: boolean = false;
  @State showEditReminderDialog: boolean = false;
  
  // 农药推荐相关状态
  @State diseaseInput: string = ''; // 病虫害输入
  @State fieldAreaInput: string = ''; // 农田面积输入
  @State budgetInput: string = ''; // 预算输入
  @State recommendedPesticides: AIRecommendedPesticide[] = []; // AI推荐的农药列表
  @State combinationAdvice: string = ''; // 配合使用建议
  @State recommendSummary: string = ''; // 推荐总结
  @State isRecommending: boolean = false; // 是否正在推荐
  @State selectedPesticide: AIRecommendedPesticide | null = null; // 选中查看详情的农药
  @State showPesticideDetail: boolean = false;  // 是否显示农药详情
  @State isSavingFavorite: boolean = false; // 是否正在保存收藏
  @State currentFavoriteId: number | null = null; // 当前推荐方案的收藏ID
  @State isFavorited: boolean = false; // 当前推荐方案是否已收藏
  
  // 农药列表相关（完整农药库）
  @State pesticideList: Pesticide[] = []; // 农药列表
  @State showPesticideList: boolean = false; // 是否显示农药列表
  @State pesticideSearchKeyword: string = ''; // 搜索关键词
  @State pesticideCategory: string = 'all'; // 农药分类
  @State currentPage: number = 1; // 当前页
  @State totalPages: number = 1; // 总页数
  
  // 对话框控制器
  private addDialogController: CustomDialogController | null = null;
  private editDialogController: CustomDialogController | null = null;
  private addReminderDialogController: CustomDialogController | null = null;
  private editReminderDialogController: CustomDialogController | null = null;
  @State isLoading: boolean = false;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;
  
  // 表单状态
  @State formTitle: string = '';
  @State formDescription: string = '';
  @State formType: string = 'seeding';
  @State formDate: string = '';
  @State formReminderTime: string = '';  // 提醒时间，格式：HH:mm
  @State formLocation: string = '';
  @State formCost: string = '';
  @State formNotes: string = '';
  @State editingActivity: FarmActivityInfo | null = null;
  
  // 提醒表单状态
  @State reminderTitle: string = '';
  @State reminderDescription: string = '';
  @State reminderActivityType: string = 'seeding';
  @State reminderDate: string = '';
  @State reminderIsRepeating: boolean = false;
  @State reminderRepeatInterval: string = '';
  @State editingReminder: FarmReminderInfo | null = null;
  
  // 日历相关状态
  @State currentYear: number = new Date().getFullYear();
  @State currentMonth: number = new Date().getMonth() + 1;
  @State selectedDate: string = '';
  @State calendarDates: number[] = [];
  @State monthActivities: FarmActivityInfo[] = [];

  private apiService = ApiService.getInstance();
  private reminderService = ReminderService.getInstance();
  
  // 刷新回调注册函数（从父组件传入）
  registerRefresh?: (callback: () => Promise<void>) => void;

  aboutToAppear() {
    console.info('[FarmManagement] 🔥 组件初始化，强制清空所有缓存数据');
    // 强制清空数据，避免使用任何缓存
    this.farmActivities = [];
    this.reminders = [];
    
    // 初始化日历
    this.initializeCalendar();
    
    // 注册刷新回调
    if (this.registerRefresh) {
      this.registerRefresh(this.refreshData.bind(this));
    }
    
    // 延迟加载，确保UI完全初始化
    setTimeout(() => {
      this.loadFarmData();
    }, 100);
  }
  
  // 刷新数据的方法
  private async refreshData(): Promise<void> {
    console.info('[FarmManagement] 开始刷新农事管理数据');
    
    // 强制清空数据，避免使用任何缓存
    this.farmActivities = [];
    this.reminders = [];
    
    // 重新加载数据
    await this.loadFarmData();
    
    console.info('[FarmManagement] 农事管理数据刷新完成');
  }

  // 加载农事数据
  private async loadFarmData() {
    try {
      this.isLoading = true;
      console.info('[FarmManagement] 开始加载农事数据');

      await Promise.all([
        this.loadFarmActivities(),
        this.loadFarmReminders(),
        this.loadPesticideList()  // 自动加载农药列表
      ]);

      console.info('[FarmManagement] 农事数据加载完成');
    } catch (error) {
      console.error('[FarmManagement] 加载农事数据失败:', error);
      this.showToastMessage('加载数据失败，请重试', ToastType.ERROR);
    } finally {
      this.isLoading = false;
    }
  }

  // 加载农事活动
  private async loadFarmActivities() {
    try {
      console.info('[FarmManagement] 🌐 开始发送API请求获取农事活动...');
      const apiUrl = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities?page=1&size=50`;
      console.info('[FarmManagement] 🔗 API地址:', apiUrl);
      console.info('[FarmManagement] 🕒 请求时间:', new Date().toISOString());
      
      const response = await this.apiService.getFarmActivities(1, 50);
      
      console.info('[FarmManagement] 🌐 API响应完整数据:', JSON.stringify(response, null, 2));
      console.info('[FarmManagement] 📊 响应成功状态:', response?.success);
      console.info('[FarmManagement] 📊 响应数据是否存在:', !!response?.data);
      
      if (response && response.success && response.data) {
        if (response.data.records && Array.isArray(response.data.records)) {
          this.farmActivities = response.data.records;
          console.info(`[FarmManagement] ✅ 成功从后端加载到 ${this.farmActivities.length} 条农事活动`);
          console.info('[FarmManagement] 📊 第一条活动数据:', this.farmActivities.length > 0 ? JSON.stringify(this.farmActivities[0], null, 2) : '无数据');
          console.info('[FarmManagement] 📊 所有活动标题:', this.farmActivities.map(a => a.title));
        } else {
          console.warn('[FarmManagement] ⚠️ 响应数据格式错误，records不是数组:', typeof response.data.records);
          this.farmActivities = [];
        }
      } else {
        console.warn('[FarmManagement] ⚠️ API请求失败或数据为空');
        console.warn('[FarmManagement] 📊 response对象:', response);
        this.farmActivities = [];
        this.showToastMessage('API请求失败，请检查后端服务', ToastType.WARNING);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 加载农事活动异常:', error);
      console.error('[FarmManagement] 🔍 异常类型:', typeof error);
      console.error('[FarmManagement] 🔍 异常消息:', error?.message || '未知错误');
      this.showToastMessage(`连接失败: ${error?.message || '网络异常'}`, ToastType.ERROR);
      this.farmActivities = [];
    }
  }

  // 加载农事提醒
  private async loadFarmReminders() {
    try {
      console.info('[FarmManagement] 🌐 开始发送API请求获取农事提醒...');
      const response = await this.apiService.getFarmReminders();
      console.info('[FarmManagement] 🌐 提醒API响应:', JSON.stringify(response, null, 2));
      
      if (response.success && response.data) {
        this.reminders = response.data;
        console.info(`[FarmManagement] ✅ 成功从后端加载到 ${this.reminders.length} 条农事提醒`);
      } else {
        console.warn('[FarmManagement] ⚠️ 提醒API请求成功但数据为空');
        this.reminders = [];
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 加载农事提醒失败:', error);
      this.reminders = [];
    }
  }
  

  // 取消治疗措施收藏
  private async removeTreatmentFavorite() {
    if (!this.currentFavoriteId) {
      this.showToastMessage('没有找到收藏记录', ToastType.WARNING);
      return;
    }

    this.isSavingFavorite = true;

    try {
      console.info('🗑️ 开始取消治疗措施收藏');
      
      // 调用API删除收藏
      const response = await this.apiService.deleteTreatmentFavorite(this.currentFavoriteId.toString());
      
      if (response.success) {
        console.info('✅ 治疗措施收藏取消成功');
        this.showToastMessage('已取消收藏', ToastType.SUCCESS);
        
        // 更新收藏状态
        this.isFavorited = false;
        this.currentFavoriteId = null;
      } else {
        console.error('❌ 治疗措施收藏取消失败:', response.message);
        this.showToastMessage('取消收藏失败，请重试', ToastType.ERROR);
        // 如果取消失败，可能是收藏已经不存在，重置状态
        this.isFavorited = false;
        this.currentFavoriteId = null;
      }
    } catch (error) {
      console.error('❌ 取消治疗措施收藏异常:', JSON.stringify(error));
      const errorMsg = error instanceof Error ? error.message : '未知错误';
      this.showToastMessage(`取消收藏失败: ${errorMsg}`, ToastType.ERROR);
    } finally {
      this.isSavingFavorite = false;
    }
  }

  // 重置收藏状态（当获取新的AI推荐时调用）
  private resetFavoriteState() {
    this.isFavorited = false;
    this.currentFavoriteId = null;
    this.isSavingFavorite = false;
  }

  // 显示Toast消息
  private showToastMessage(message: string, type: ToastType = ToastType.INFO) {
    this.toastMessage = message;
    this.toastType = type;
    this.showToast = true;
    
    setTimeout(() => {
      this.showToast = false;
    }, 3000);
  }

  // 获取活动类型配置
  private getActivityTypeConfig(type: string): ActivityTypeConfig {
    const config = BusinessConstants.FARM_ACTIVITY_TYPES[type];
    return config || BusinessConstants.FARM_ACTIVITY_TYPES['other'];
  }

  // 清理表单数据
  private clearForm() {
    this.formTitle = '';
    this.formDescription = '';
    this.formType = 'seeding';
    this.formDate = '';
    this.formReminderTime = '';
    this.formLocation = '';
    this.formCost = '';
    this.formNotes = '';
    this.editingActivity = null;
  }
  
  // 清理提醒表单数据
  private clearReminderForm() {
    this.reminderTitle = '';
    this.reminderDescription = '';
    this.reminderActivityType = 'seeding';
    this.reminderDate = '';
    this.reminderIsRepeating = false;
    this.reminderRepeatInterval = '';
    this.editingReminder = null;
  }

  // 添加农事活动
  private addFarmActivity() {
    console.info('[FarmManagement] 执行添加农事活动');
    this.clearForm();
    // 设置默认日期为今天
    const today = new Date();
    this.formDate = today.getFullYear() + '-' + 
                   String(today.getMonth() + 1).padStart(2, '0') + '-' + 
                   String(today.getDate()).padStart(2, '0');
    console.info('[FarmManagement] 显示添加对话框，formDate:', this.formDate);
    
    // 使用CustomDialog
    this.addDialogController = new CustomDialogController({
      builder: () => {
        this.ActivityFormDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[FarmManagement] 添加对话框被取消');
        this.clearForm();
      }
    });
    
    this.addDialogController.open();
    console.info('[FarmManagement] 对话框已打开');
  }
  
  // 添加农事提醒
  private addReminder() {
    console.info('[FarmManagement] 执行添加提醒');
    this.clearReminderForm();
    // 设置默认日期为今天
    const today = new Date();
    this.reminderDate = today.getFullYear() + '-' + 
                       String(today.getMonth() + 1).padStart(2, '0') + '-' + 
                       String(today.getDate()).padStart(2, '0');
    
    // 确保重复开关和间隔状态一致
    if (this.reminderIsRepeating && !this.reminderRepeatInterval.trim()) {
      this.reminderRepeatInterval = 'daily';
      console.info('[FarmManagement] 设置初始默认重复间隔为daily');
    }
    
    console.info('[FarmManagement] 显示提醒对话框，reminderDate:', this.reminderDate, 'isRepeating:', this.reminderIsRepeating, 'interval:', this.reminderRepeatInterval);
    
    // 使用CustomDialog
    this.addReminderDialogController = new CustomDialogController({
      builder: () => {
        this.ReminderFormDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[FarmManagement] 添加提醒对话框被取消');
        this.clearReminderForm();
      }
    });
    
    this.addReminderDialogController.open();
    console.info('[FarmManagement] 提醒对话框已打开');
  }

  // 编辑农事活动
  private editFarmActivity(activity: FarmActivityInfo) {
    this.editingActivity = activity;
    this.formTitle = activity.title;
    this.formDescription = activity.description;
    this.formType = activity.type;
    this.formDate = activity.activityDate;
    this.formReminderTime = activity.reminderTime || '';
    this.formLocation = activity.location || '';
    this.formCost = activity.cost ? activity.cost.toString() : '';
    this.formNotes = activity.notes || '';
    
    // 使用CustomDialog
    this.editDialogController = new CustomDialogController({
      builder: () => {
        this.ActivityEditDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[FarmManagement] 编辑对话框被取消');
        this.clearForm();
      }
    });
    
    this.editDialogController.open();
    console.info('[FarmManagement] 编辑对话框已打开');
  }
  
  // 编辑农事提醒
  private editReminder(reminder: FarmReminderInfo) {
    this.editingReminder = reminder;
    this.reminderTitle = reminder.title;
    this.reminderDescription = reminder.description;
    this.reminderActivityType = reminder.activityType;
    this.reminderDate = reminder.scheduledDate;
    this.reminderIsRepeating = reminder.isRepeating;
    this.reminderRepeatInterval = reminder.repeatInterval || '';
    
    // 使用CustomDialog
    this.editReminderDialogController = new CustomDialogController({
      builder: () => {
        this.ReminderEditDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[FarmManagement] 编辑提醒对话框被取消');
        this.clearReminderForm();
      }
    });
    
    this.editReminderDialogController.open();
    console.info('[FarmManagement] 编辑提醒对话框已打开');
  }

  // 删除农事活动
  private async deleteFarmActivity(activity: FarmActivityInfo) {
    try {
      console.info('[FarmManagement] 🗑️ 开始删除农事活动:', activity.id);
      const response = await this.apiService.deleteFarmActivity(activity.id);
      
      if (response.success) {
        this.showToastMessage('农事活动删除成功', ToastType.SUCCESS);
        
        // 取消定时提醒
        this.reminderService.cancelReminder(activity.id);
        
        // 从本地数组中移除
        const index = this.farmActivities.findIndex(a => a.id === activity.id);
        if (index > -1) {
          this.farmActivities.splice(index, 1);
        }
        console.info('[FarmManagement] ✅ 农事活动删除成功');
      } else {
        this.showToastMessage('删除失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 删除农事活动失败:', error);
      this.showToastMessage('删除失败，请重试', ToastType.ERROR);
    }
  }

  // 提交创建农事活动
  private async submitCreateActivity() {
    if (!this.validateForm()) return;

    try {
      console.info('[FarmManagement] 📝 开始创建农事活动...');
      const activityData: FarmActivityCreateRequest = {
        type: this.formType,
        title: this.formTitle,
        description: this.formDescription,
        activityDate: this.formDate,
        reminderTime: this.formReminderTime || undefined,
        location: this.formLocation || undefined,
        cost: this.formCost ? parseFloat(this.formCost) : undefined,
        notes: this.formNotes || undefined,
        completed: false
      };

      console.info('[FarmManagement] 📝 创建请求数据:', JSON.stringify(activityData, null, 2));
      
      const response = await this.apiService.createFarmActivity(activityData);
      console.info('[FarmManagement] 📝 创建响应:', JSON.stringify(response, null, 2));
      
      if (response.success && response.data) {
        this.showToastMessage('农事活动创建成功', ToastType.SUCCESS);
        this.addDialogController?.close();
        this.clearForm();
        // 添加到本地数组
        this.farmActivities.unshift(response.data);
        console.info('[FarmManagement] ✅ 农事活动创建成功');
        
        // 设置定时提醒（像闹钟一样）
        if (response.data.reminderTime) {
          this.reminderService.scheduleReminder(response.data);
          this.showToastMessage('⏰ 提醒已设置，到时将自动通知', ToastType.SUCCESS);
        }
      } else {
        this.showToastMessage('创建失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 创建农事活动失败:', error);
      this.showToastMessage('创建失败，请检查网络连接', ToastType.ERROR);
    }
  }

  // 提交编辑农事活动
  private async submitEditActivity() {
    if (!this.validateForm() || !this.editingActivity) return;

    try {
      console.info('[FarmManagement] ✏️ 开始编辑农事活动:', this.editingActivity.id);
      const activityData: FarmActivityUpdateRequest = {
        id: this.editingActivity.id,
        type: this.formType,
        title: this.formTitle,
        description: this.formDescription,
        activityDate: this.formDate,
        reminderTime: this.formReminderTime || undefined,
        location: this.formLocation || undefined,
        cost: this.formCost ? parseFloat(this.formCost) : undefined,
        notes: this.formNotes || undefined
      };

      const response = await this.apiService.updateFarmActivity(this.editingActivity.id, activityData);
      
      if (response.success && response.data) {
        this.showToastMessage('农事活动更新成功', ToastType.SUCCESS);
        
        // 先保存editingActivity的id，再清空表单
        const editingActivityId = this.editingActivity.id;
        this.editDialogController?.close();
        this.clearForm();
        
        // 更新本地数组
        const index = this.farmActivities.findIndex(a => a.id === editingActivityId);
        if (index > -1) {
          this.farmActivities[index] = response.data;
        }
        console.info('[FarmManagement] ✅ 农事活动更新成功');
        
        // 重新设置定时提醒
        if (response.data.reminderTime) {
          this.reminderService.scheduleReminder(response.data);
          this.showToastMessage('⏰ 提醒已更新', ToastType.SUCCESS);
        } else {
          // 如果移除了提醒时间，取消定时器
          this.reminderService.cancelReminder(response.data.id);
        }
      } else {
        this.showToastMessage('更新失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 编辑农事活动失败:', error);
      this.showToastMessage('更新失败，请检查网络连接', ToastType.ERROR);
    }
  }

  // 切换完成状态
  private async toggleActivityCompleted(activity: FarmActivityInfo) {
    try {
      const newStatus = !activity.completed;
      console.info('[FarmManagement] 🔄 切换活动完成状态:', activity.id, newStatus);
      
      const response = await this.apiService.markFarmActivityCompleted(activity.id, newStatus);
      
      if (response.success) {
        this.showToastMessage(newStatus ? '活动已标记为完成' : '活动已标记为未完成', ToastType.SUCCESS);
        // 更新本地状态
        activity.completed = newStatus;
        console.info('[FarmManagement] ✅ 活动状态切换成功');
      } else {
        this.showToastMessage('状态更新失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 切换活动状态失败:', error);
      this.showToastMessage('状态更新失败，请重试', ToastType.ERROR);
    }
  }

  // 提交创建提醒
  private async submitCreateReminder() {
    console.info('[FarmManagement] 🚀 submitCreateReminder 方法被调用');
    if (!this.validateReminderForm()) {
      console.info('[FarmManagement] ❌ 提醒表单验证失败');
      return;
    }
    console.info('[FarmManagement] ✅ 提醒表单验证通过');

    try {
      console.info('[FarmManagement] 📝 开始创建农事提醒...');
      const reminderData: FarmReminderCreateRequest = {
        activityType: this.reminderActivityType,
        title: this.reminderTitle,
        description: this.reminderDescription,
        scheduledDate: this.reminderDate,
        isRepeating: this.reminderIsRepeating,
        repeatInterval: this.reminderIsRepeating ? this.reminderRepeatInterval : undefined,
        enabled: true
      };

      console.info('[FarmManagement] 📝 创建提醒请求数据:', JSON.stringify(reminderData, null, 2));
      
      const response = await this.apiService.createFarmReminder(reminderData);
      console.info('[FarmManagement] 📝 创建提醒响应:', JSON.stringify(response, null, 2));
      
      if (response.success && response.data) {
        this.showToastMessage('农事提醒创建成功', ToastType.SUCCESS);
        this.addReminderDialogController?.close();
        this.clearReminderForm();
        // 添加到本地数组
        this.reminders.unshift(response.data);
        console.info('[FarmManagement] ✅ 农事提醒创建成功');
      } else {
        this.showToastMessage('创建提醒失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 创建农事提醒失败:', error);
      this.showToastMessage('创建提醒失败，请检查网络连接', ToastType.ERROR);
    }
  }

  // 提交编辑提醒
  private async submitEditReminder() {
    if (!this.validateReminderForm() || !this.editingReminder) return;

    try {
      console.info('[FarmManagement] ✏️ 开始编辑农事提醒:', this.editingReminder.id);
      const reminderData: FarmReminderCreateRequest = {
        activityType: this.reminderActivityType,
        title: this.reminderTitle,
        description: this.reminderDescription,
        scheduledDate: this.reminderDate,
        isRepeating: this.reminderIsRepeating,
        repeatInterval: this.reminderIsRepeating ? this.reminderRepeatInterval : undefined,
        enabled: true
      };

      const response = await this.apiService.updateReminder(this.editingReminder.id, reminderData);
      
      if (response.success && response.data) {
        this.showToastMessage('农事提醒更新成功', ToastType.SUCCESS);
        
        // 先保存editingReminder的id，再清空表单
        const editingReminderId = this.editingReminder.id;
        this.editReminderDialogController?.close();
        this.clearReminderForm();
        
        // 更新本地数组
        const index = this.reminders.findIndex(r => r.id === editingReminderId);
        if (index > -1) {
          this.reminders[index] = response.data;
        }
        console.info('[FarmManagement] ✅ 农事提醒更新成功');
      } else {
        this.showToastMessage('更新提醒失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 编辑农事提醒失败:', error);
      this.showToastMessage('更新提醒失败，请检查网络连接', ToastType.ERROR);
    }
  }


  // 删除提醒
  private async deleteReminder(reminder: FarmReminderInfo) {
    try {
      console.info('[FarmManagement] 🗑️ 开始删除农事提醒:', reminder.id);
      const response = await this.apiService.deleteReminder(reminder.id);
      
      if (response.success) {
        this.showToastMessage('农事提醒删除成功', ToastType.SUCCESS);
        // 从本地数组中移除
        const index = this.reminders.findIndex(r => r.id === reminder.id);
        if (index > -1) {
          this.reminders.splice(index, 1);
        }
        console.info('[FarmManagement] ✅ 农事提醒删除成功');
      } else {
        this.showToastMessage('删除失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[FarmManagement] ❌ 删除农事提醒失败:', error);
      this.showToastMessage('删除失败，请重试', ToastType.ERROR);
    }
  }

  // 表单验证
  private validateForm(): boolean {
    if (!this.formTitle.trim()) {
      this.showToastMessage('请输入活动标题', ToastType.WARNING);
      return false;
    }
    if (!this.formDescription.trim()) {
      this.showToastMessage('请输入活动描述', ToastType.WARNING);
      return false;
    }
    if (!this.formDate.trim()) {
      this.showToastMessage('请选择活动日期', ToastType.WARNING);
      return false;
    }
    if (this.formCost && isNaN(parseFloat(this.formCost))) {
      this.showToastMessage('请输入正确的成本金额', ToastType.WARNING);
      return false;
    }
    return true;
  }
  
  // 提醒表单验证
  private validateReminderForm(): boolean {
    console.info('[FarmManagement] 🔍 开始验证提醒表单');
    console.info('[FarmManagement] 表单数据:', JSON.stringify({
      title: this.reminderTitle,
      description: this.reminderDescription,
      date: this.reminderDate,
      activityType: this.reminderActivityType,
      isRepeating: this.reminderIsRepeating,
      repeatInterval: this.reminderRepeatInterval
    }, null, 2));
    
    if (!this.reminderTitle.trim()) {
      console.info('[FarmManagement] ❌ 提醒标题为空');
      this.showToastMessage('请输入提醒标题', ToastType.WARNING);
      return false;
    }
    if (!this.reminderDescription.trim()) {
      console.info('[FarmManagement] ❌ 提醒描述为空');
      this.showToastMessage('请输入提醒描述', ToastType.WARNING);
      return false;
    }
    if (!this.reminderDate.trim()) {
      console.info('[FarmManagement] ❌ 提醒日期为空');
      this.showToastMessage('请选择提醒日期', ToastType.WARNING);
      return false;
    }
    if (this.reminderIsRepeating && !this.reminderRepeatInterval.trim()) {
      console.info('[FarmManagement] ❌ 重复间隔为空, isRepeating:', this.reminderIsRepeating, 'interval:', this.reminderRepeatInterval);
      this.showToastMessage('开启重复提醒时必须选择重复间隔', ToastType.WARNING);
      return false;
    }
    console.info('[FarmManagement] ✅ 提醒表单验证通过');
    return true;
  }

  // 切换提醒启用状态
  private async toggleReminderEnabled(reminderId: string, enabled: boolean) {
    try {
      const response = await this.apiService.toggleFarmReminderEnabled(reminderId, enabled);
      if (response.success) {
        this.showToastMessage(enabled ? '提醒已启用' : '提醒已禁用', ToastType.SUCCESS);
        // 更新本地状态
        const reminder = this.reminders.find(r => r.id === reminderId);
        if (reminder) {
          reminder.enabled = enabled;
        }
      }
    } catch (error) {
      console.error('[FarmManagement] 切换提醒状态失败:', error);
      this.showToastMessage('操作失败，请重试', ToastType.ERROR);
      // 恢复开关状态
      const reminder = this.reminders.find(r => r.id === reminderId);
      if (reminder) {
        reminder.enabled = !enabled;
      }
    }
  }

  // 获取重复间隔文本
  private getRepeatText(repeatInterval: string): string {
    switch (repeatInterval) {
      case 'daily': return '每日';
      case 'weekly': return '每周';
      case 'monthly': return '每月';
      default: return '自定义';
    }
  }

  // 显示日期选择对话框
  private showDatePickerDialog() {
    // 解析当前日期，如果有的话
    let selectedDate = new Date();
    
    if (this.formDate) {
      const parts = this.formDate.split('-');
      if (parts.length === 3) {
        const year = parseInt(parts[0]);
        const month = parseInt(parts[1]) - 1;  // 月份从0开始
        const day = parseInt(parts[2]);
        selectedDate = new Date(year, month, day);
      }
    }
    
    DatePickerDialog.show({
      start: new Date('2020-01-01'),
      end: new Date('2030-12-31'),
      selected: selectedDate,
      lunar: false,  // 不使用农历
      onAccept: (value: DatePickerResult) => {
        // 格式化为YYYY-MM-DD
        const year = value.year ?? new Date().getFullYear();
        const month = ((value.month ?? 0) + 1).toString().padStart(2, '0');
        const day = (value.day ?? 1).toString().padStart(2, '0');
        this.formDate = `${year}-${month}-${day}`;
        console.info('[FarmManagement] 选择的日期:', this.formDate);
      },
      onCancel: () => {
        console.info('[FarmManagement] 取消选择日期');
      },
      onChange: (value: DatePickerResult) => {
        const month = value.month ?? 0;
        const day = value.day ?? 1;
        console.info('[FarmManagement] 日期变化:', value.year, '-', month + 1, '-', day);
      }
    });
  }

  // 显示日期时间选择对话框（提醒时间）
  private showTimePickerDialog() {
    // 解析当前日期时间，如果有的话
    let selectedDate = new Date();
    
    if (this.formReminderTime) {
      // 格式: yyyy-MM-dd HH:mm
      const parts = this.formReminderTime.split(' ');
      if (parts.length === 2) {
        const dateParts = parts[0].split('-');
        const timeParts = parts[1].split(':');
        
        if (dateParts.length === 3 && timeParts.length === 2) {
          const year = parseInt(dateParts[0]);
          const month = parseInt(dateParts[1]) - 1;
          const day = parseInt(dateParts[2]);
          const hour = parseInt(timeParts[0]);
          const minute = parseInt(timeParts[1]);
          selectedDate = new Date(year, month, day, hour, minute);
        }
      }
    } else if (this.formDate) {
      // 如果有活动日期，默认使用活动日期 + 当前时间
      const dateParts = this.formDate.split('-');
      if (dateParts.length === 3) {
        const year = parseInt(dateParts[0]);
        const month = parseInt(dateParts[1]) - 1;
        const day = parseInt(dateParts[2]);
        selectedDate = new Date(year, month, day, 8, 0); // 默认早上8点
      }
    }
    
    // 先选择日期
    DatePickerDialog.show({
      start: new Date('2020-01-01'),
      end: new Date('2030-12-31'),
      selected: selectedDate,
      lunar: false,
      onAccept: (dateValue: DatePickerResult) => {
        const year = dateValue.year ?? new Date().getFullYear();
        const month = (dateValue.month ?? 0);
        const day = dateValue.day ?? 1;
        
        // 再选择时间
        TimePickerDialog.show({
          selected: selectedDate,
          useMilitaryTime: true,
          onAccept: (timeValue: TimePickerResult) => {
            const hour = (timeValue.hour ?? 8).toString().padStart(2, '0');
            const minute = (timeValue.minute ?? 0).toString().padStart(2, '0');
            const monthStr = (month + 1).toString().padStart(2, '0');
            const dayStr = day.toString().padStart(2, '0');
            
            this.formReminderTime = `${year}-${monthStr}-${dayStr} ${hour}:${minute}`;
            console.info('[FarmManagement] 选择的提醒时间:', this.formReminderTime);
          },
          onCancel: () => {
            console.info('[FarmManagement] 取消选择时间');
          }
        });
      },
      onCancel: () => {
        console.info('[FarmManagement] 取消选择日期');
      }
    });
  }

  @Builder
  ActivityListView() {
    Column({ space: 12 }) {
      // 头部统计
      Row() {
        Column({ space: 4 }) {
          Text('总活动')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
          
          Text(`${this.farmActivities.length}`)
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.PRIMARY)
        }

        Column({ space: 4 }) {
          Text('已完成')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
          
          Text(`${this.farmActivities.filter(a => a.completed).length}`)
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.SUCCESS)
        }

        Column({ space: 4 }) {
          Text('总成本')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
          
          Text(`¥${this.farmActivities.reduce((sum, a) => sum + (a.cost || 0), 0)}`)
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.WARNING)
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .padding(Spacing.MEDIUM)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(12)

      // 活动列表
      if (this.isLoading) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(32)
            .height(32)
            .color(Colors.PRIMARY)
          
          Text('加载中...')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
        }
        .width('100%')
        .height(150)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        ForEach(this.farmActivities, (activity: FarmActivityInfo) => {
          Column({ space: 8 }) {
            Row({ space: 12 }) {
              // 活动类型图标
              Column() {
                Text(this.getActivityTypeConfig(activity.type).icon)
                  .fontSize(24)
              }
              .width(48)
              .height(48)
              .backgroundColor(this.getActivityTypeConfig(activity.type).color + '20')
              .borderRadius(8)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)

              // 活动信息
              Column({ space: 4 }) {
                Row() {
                  Text(activity.title)
                    .fontSize(FontSizes.MEDIUM)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Colors.TEXT_PRIMARY)

                  Blank()

                  // 完成状态切换
                  Toggle({ type: ToggleType.Switch, isOn: activity.completed })
                    .selectedColor(Colors.SUCCESS)
                    .onChange((isOn: boolean) => {
                      this.toggleActivityCompleted(activity);
                    })
                }
                .width('100%')

                Text(activity.description)
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })

                Row() {
                  Text(`📅 ${activity.activityDate}`)
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_SECONDARY)

                  if (activity.reminderTime) {
                    Text(`⏰ ${activity.reminderTime}`)
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.WARNING)
                      .fontWeight(FontWeight.Medium)
                      .margin({ left: 12 })
                  }

                  if (activity.location) {
                    Text(`📍 ${activity.location}`)
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)
                      .margin({ left: 12 })
                  }

                  if (activity.cost) {
                    Text(`💰 ¥${activity.cost}`)
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)
                      .margin({ left: 12 })
                  }
                }

              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }

            // 操作按钮
            Row({ space: 8 }) {
              Row() {
                Image($r('app.media.Edit'))
                  .width(24)
                  .height(24)
                  .fillColor(Colors.PRIMARY)
                  .onClick(() => {
                    this.editFarmActivity(activity);
                  })
              }
              .width(60)
              .height(32)
              .justifyContent(FlexAlign.Center)
              .layoutWeight(1)

              Row() {
                Image($r('app.media.delete'))
                  .width(24)
                  .height(24)
                  .fillColor(Colors.ERROR)
                  .onClick(() => {
                    AlertDialog.show({
                      title: '确认删除',
                      message: `确定要删除农事活动“${activity.title}”吗？`,
                      primaryButton: {
                        value: '删除',
                        action: () => {
                          this.deleteFarmActivity(activity);
                        }
                      },
                      secondaryButton: {
                        value: '取消',
                        action: () => {}
                      }
                    });
                  })
              }
              .width(60)
              .height(32)
              .justifyContent(FlexAlign.Center)
              .layoutWeight(1)

              Text(activity.completed ? '✅ 已完成' : '⏳ 进行中')
                .fontSize(FontSizes.SMALL)
                .fontColor(activity.completed ? Colors.SUCCESS : Colors.WARNING)
                .layoutWeight(1)
                .textAlign(TextAlign.End)
            }
            .width('100%')
          }
          .width('100%')
          .padding(12)
          .backgroundColor(Colors.SURFACE)
          .borderRadius(8)
        })

        // 空状态
        if (this.farmActivities.length === 0) {
          Column({ space: 12 }) {
            Text('📝')
              .fontSize(48)
              .opacity(0.3)

            Text('暂无农事活动')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_SECONDARY)

            Text('点击添加按钮创建农事活动')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(200)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
      }
    }
  }

  @Builder
  CalendarView() {
    Column({ space: 16 }) {
      // 月份选择头部
      Row() {
        Text('◀')
          .fontSize(FontSizes.LARGE)
          .fontColor(Colors.PRIMARY)
          .padding(8)
          .onClick(() => {
            this.previousMonth();
          })

        Text(`${this.currentYear}年${this.currentMonth}月`)
          .fontSize(FontSizes.LARGE)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Text('▶')
          .fontSize(FontSizes.LARGE)
          .fontColor(Colors.PRIMARY)
          .padding(8)
          .onClick(() => {
            this.nextMonth();
          })
      }
      .width('100%')
      .padding(Spacing.MEDIUM)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(12)

      // 日历网格
      Column({ space: 8 }) {
        // 星期标题
        Row() {
          ForEach(['日', '一', '二', '三', '四', '五', '六'], (dayName: string) => {
            Text(dayName)
              .fontSize(FontSizes.NORMAL)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_SECONDARY)
              .width('14.28%')
              .textAlign(TextAlign.Center)
              .padding({ top: 8, bottom: 8 })
          })
        }
        .width('100%')

        // 日历日期网格
        Grid() {
          ForEach(this.calendarDates, (day: number, index: number) => {
            GridItem() {
              this.CalendarDateItem(day)
            }
          })
        }
        .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
        .rowsGap(4)
        .columnsGap(4)
        .width('100%')
      }
      .width('100%')
      .padding(Spacing.MEDIUM)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(12)
      
      // 选中日期的活动详情
      if (this.selectedDate) {
        this.SelectedDateActivities()
      }
    }
  }
  
  @Builder
  CalendarDateItem(day: number) {
    Stack() {
      Column() {
        // 只有当day不为0时才显示内容
        if (day !== 0) {
          Column({ space: 2 }) {
            Text(day.toString())
              .fontSize(FontSizes.NORMAL)
              .fontColor(this.isToday(day) ? Colors.SURFACE : 
                        this.isSelectedDate(day) ? Colors.SURFACE : Colors.TEXT_PRIMARY)
              .fontWeight(this.isToday(day) ? FontWeight.Bold : FontWeight.Normal)
            
            // 活动指示点 - 需要通过状态变量来处理
            Row({ space: 2 }) {
              ForEach(this.getDateActivities(day).slice(0, 3), (activity: FarmActivityInfo) => {
                Circle({ width: 4, height: 4 })
                  .fill(this.getActivityTypeConfig(activity.type).color)
              })
              
              if (this.getDateActivities(day).length > 3) {
                Text(`+${this.getDateActivities(day).length - 3}`)
                  .fontSize(FontSizes.EXTRA_SMALL)
                  .fontColor(Colors.TEXT_DISABLED)
              }
            }
          }
          .width('100%')
          .height(40)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(this.isToday(day) ? Colors.PRIMARY : 
                          this.isSelectedDate(day) ? Colors.SECONDARY : 'transparent')
          .borderRadius(6)
          .onClick(() => {
            this.selectDate(day);
          })
        } else {
          // 空白日期
          Text('')
            .width('100%')
            .height(40)
        }
      }
    }
    .width('100%')
    .height(40)
  }
  
  @Builder
  SelectedDateActivities() {
    Column({ space: 12 }) {
      Text(`${this.selectedDate} 的农事活动`)
        .fontSize(FontSizes.MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(Colors.TEXT_PRIMARY)
      
      // 使用状态变量和条件渲染
      if (this.selectedDate) {
        // 获取当前选中日期的活动
        ForEach(this.getDateActivities(parseInt(this.selectedDate.split('-')[2])), (activity: FarmActivityInfo) => {
          Row({ space: 12 }) {
            // 活动类型图标
            Column() {
              Text(this.getActivityTypeConfig(activity.type).icon)
                .fontSize(20)
            }
            .width(36)
            .height(36)
            .backgroundColor(this.getActivityTypeConfig(activity.type).color + '20')
            .borderRadius(6)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)

            // 活动信息
            Column({ space: 4 }) {
              Text(activity.title)
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              Text(activity.description)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                
              Text(activity.completed ? '✅ 已完成' : '⏳ 进行中')
                .fontSize(FontSizes.SMALL)
                .fontColor(activity.completed ? Colors.SUCCESS : Colors.WARNING)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(8)
          .backgroundColor(Colors.BACKGROUND)
          .borderRadius(6)
        })
        
        // 空状态显示
        if (this.selectedDate && this.getDateActivities(parseInt(this.selectedDate.split('-')[2])).length === 0) {
          Column({ space: 8 }) {
            Text('📝')
              .fontSize(32)
              .opacity(0.3)
            
            Text('这天没有安排农事活动')
              .fontSize(FontSizes.NORMAL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
          .width('100%')
          .height(100)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
      }
    }
    .width('100%')
    .padding(Spacing.MEDIUM)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(12)
  }

  @Builder
  FarmAssistantView() {
    Column({ space: 16 }) {
      // 说明卡片
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Text('🤖')
            .fontSize(24)
          
          Text('AI智能助手')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
        }
        
        Text('AI可以调用专业工具帮您完成以下任务：')
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_SECONDARY)
      }
      .width('100%')
      .padding(12)
      .backgroundColor(Colors.PRIMARY + '10')
      .borderRadius(12)
      
      // AI自主任务功能
      Column({ space: 8 }) {
        // 1. 智能农事计划生成
        this.AIToolCard(
          '📅',
          '智能农事计划生成',
          'AI分析您的田地情况、气候数据，自动创建全年农事日历并设置提醒',
          '生成计划',
          () => {
            this.showToastMessage('AI正在生成智能农事计划...', ToastType.INFO);
            // AI工具链：获取田地信息 → 查询气候数据 → 调用RAG知识库 → 创建农事活动 → 设置提醒
          }
        )
        
        // 2. 病虫害风险预警
        this.AIToolCard(
          '⚠️',
          '病虫害风险预警',
          'AI持续监测天气、历史病害数据，提前预警高风险病虫害并推送防治建议',
          '启动监测',
          () => {
            this.showToastMessage('AI正在分析病虫害风险...', ToastType.INFO);
            // AI工具链：查询天气 → 读取历史病害记录 → 调用预测模型 → 生成预警 → 推送通知
          }
        )
        
        // 3. 智能配药方案
        this.AIToolCard(
          '💊',
          '智能配药方案',
          'AI根据病害类型、田地面积、天气条件，自动计算精确用药量和最佳施药时间',
          '生成方案',
          () => {
            this.showToastMessage('AI正在生成智能配药方案...', ToastType.INFO);
            // AI工具链：读取病害信息 → 查询田地面积 → 获取天气预报 → 调用用药知识库 → 计算用药量 → 生成施药时间表
          }
        )
        
        // 4. 收益优化分析
        this.AIToolCard(
          '�',
          '收益优化分析',
          'AI分析历史数据、市场价格、成本投入，给出提高收益的具体优化建议',
          '开始分析',
          () => {
            this.showToastMessage('AI正在进行收益优化分析...', ToastType.INFO);
            // AI工具链：读取农事记录 → 计算总成本 → 查询市场价格 → 分析产量数据 → 生成优化建议
          }
        )
        
        // 5. 农事报告生成
        this.AIToolCard(
          '�',
          '农事报告自动生成',
          'AI总结您的农事活动、成本支出、病害情况，自动生成可视化分析报告',
          '生成报告',
          () => {
            this.showToastMessage('AI正在生成农事报告...', ToastType.INFO);
            // AI工具链：读取所有农事记录 → 统计成本数据 → 汇总病害信息 → 生成图表 → 输出PDF报告
          }
        )
        
        // 6. 任务智能调度
        this.AIToolCard(
          '🎯',
          '任务智能调度',
          'AI根据天气预报、任务优先级、紧急程度，自动重新安排农事任务顺序',
          '优化调度',
          () => {
            this.showToastMessage('AI正在优化任务调度...', ToastType.INFO);
            // AI工具链：读取所有待办任务 → 获取7天天气预报 → 分析任务依赖关系 → 计算最优顺序 → 更新任务日期
          }
        )
      }
    }
  }
  
  // AI工具卡片
  @Builder
  AIToolCard(icon: string, title: string, description: string, buttonText: string, onClick: () => void) {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        // 图标
        Column() {
          Text(icon)
            .fontSize(32)
        }
        .width(56)
        .height(56)
        .backgroundColor(Colors.PRIMARY + '15')
        .borderRadius(12)
        .justifyContent(FlexAlign.Center)
        
        // 标题和描述
        Column({ space: 4 }) {
          Text(title)
            .fontSize(FontSizes.MEDIUM)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
          
          Text(description)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      
      // 操作按钮
      CustomButton({
        text: buttonText,
        type: ButtonType.PRIMARY,
        buttonSize: ButtonSize.MEDIUM,
        onButtonClick: onClick
      })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(12)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        // 顶部标题和操作
        Row() {
          Text('农事管理')
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)

          Blank()

          Row({ space: 8 }) {
            if (this.currentTab === 0) {
              CustomButton({
                text: '📝 添加活动',
                type: ButtonType.PRIMARY,
                buttonSize: ButtonSize.MEDIUM,
                onButtonClick: () => {
                  console.info('[FarmManagement] 点击添加活动按钮');
                  this.addFarmActivity();
                }
              })
            }
          }
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)

        // Tab选择器
        Row() {
          ForEach([
            { name: '消息提醒', icon: '🔔' },
            { name: '日历视图', icon: '📅' },
            { name: '成本管理', icon: '💰' }
          ], (tab: TabItem, index: number) => {
            Row({ space: 6 }) {
              Text(tab.icon)
                .fontSize(16)
              
              Text(tab.name)
                .fontSize(FontSizes.NORMAL)
                .fontColor(this.currentTab === index ? Colors.PRIMARY : Colors.TEXT_SECONDARY)
                .fontWeight(this.currentTab === index ? FontWeight.Medium : FontWeight.Normal)
            }
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .backgroundColor(this.currentTab === index ? Colors.PRIMARY + '20' : 'transparent')
            .borderRadius(20)
            .onClick(() => {
              this.currentTab = index;
            })
          })
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .justifyContent(FlexAlign.SpaceAround)
        .backgroundColor(Colors.SURFACE)

        // 内容区域
        Scroll() {
          Column({ space: 16 }) {
            if (this.currentTab === 0) {
              this.ActivityListView()
            } else if (this.currentTab === 1) {
              this.CalendarView()
            } else if (this.currentTab === 2) {
              this.CostManagementView()
            }

            // 底部间距
            Column()
              .height(20)
          }
          .width('100%')
          .padding(Spacing.MEDIUM)
        }
        .layoutWeight(1)
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Colors.BACKGROUND)
      
      // Toast作为覆盖层
      if (this.showToast) {
        Toast({
          message: this.toastMessage,
          type: this.toastType,
          isVisible: this.showToast
        })
        .position({ x: 0, y: 60 })
        .zIndex(1000)
      }
    }
  }

  @Builder
  ActivityFormDialog() {
    Column({ space: 16 }) {
      Text('添加农事活动')
        .fontSize(FontSizes.LARGE)
        .fontWeight(FontWeight.Bold)
        .fontColor(Colors.TEXT_PRIMARY)

      this.FormContent()

      Row({ space: 12 }) {
        CustomButton({
          text: '取消',
          type: ButtonType.OUTLINE,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            console.info('[FarmManagement] 点击取消按钮');
            this.addDialogController?.close();
            this.clearForm();
          }
        })
        .layoutWeight(1)

        CustomButton({
          text: '创建',
          type: ButtonType.PRIMARY,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            console.info('[FarmManagement] 点击创建按钮');
            this.submitCreateActivity();
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(20)
    .backgroundColor(Colors.SURFACE)
    .width('100%')
  }

  @Builder
  ActivityEditDialog() {
    Column({ space: 16 }) {
      Text('编辑农事活动')
        .fontSize(FontSizes.LARGE)
        .fontWeight(FontWeight.Bold)
        .fontColor(Colors.TEXT_PRIMARY)

      this.FormContent()

      Row({ space: 12 }) {
        CustomButton({
          text: '取消',
          type: ButtonType.OUTLINE,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            this.editDialogController?.close();
            this.clearForm();
          }
        })
        .layoutWeight(1)

        CustomButton({
          text: '保存',
          type: ButtonType.PRIMARY,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            this.submitEditActivity();
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(20)
    .backgroundColor(Colors.SURFACE)
  }

  @Builder
  FormContent() {
    Column({ space: 12 }) {
      // 活动类型选择
      Column({ space: 4 }) {
        Text('活动类型 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        Select([
          { value: '🌱 播种' },
          { value: '🌿 施肥' },
          { value: '💧 浇水' },
          { value: '🧴 喷药' },
          { value: '🌾 收获' },
          { value: '🚫 除草' },
          { value: '📋 其他' }
        ])
          .selected(this.getSelectedIndex(this.formType))
          .value(this.getTypeDisplayName(this.formType))
          .font({ size: FontSizes.NORMAL })
          .selectedOptionFont({ size: FontSizes.NORMAL })
          .optionFont({ size: FontSizes.NORMAL })
          .onSelect((index: number, value: string) => {
            const types = ['seeding', 'fertilizing', 'watering', 'spraying', 'harvesting', 'weeding', 'other'];
            this.formType = types[index];
          })
      }

      // 活动标题
      Column({ space: 4 }) {
        Text('活动标题 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextInput({ placeholder: '请输入活动标题', text: this.formTitle })
          .onChange((value: string) => {
            this.formTitle = value;
          })
          .backgroundColor(Colors.BACKGROUND)
      }

      // 活动描述
      Column({ space: 4 }) {
        Text('活动描述 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextArea({ placeholder: '请描述具体的农事活动内容', text: this.formDescription })
          .onChange((value: string) => {
            this.formDescription = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .height(80)
      }

      // 活动日期
      Column({ space: 4 }) {
        Text('活动日期 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        Row() {
          Text(this.formDate || '点击选择日期')
            .fontSize(FontSizes.NORMAL)
            .fontColor(this.formDate ? Colors.TEXT_PRIMARY : Colors.TEXT_DISABLED)
            .layoutWeight(1)
          
          Text('📆')
            .fontSize(FontSizes.LARGE)
        }
        .width('100%')
        .height(48)
        .padding({ left: 12, right: 12 })
        .backgroundColor(Colors.BACKGROUND)
        .borderRadius(8)
        .onClick(() => {
          this.showDatePickerDialog();
        })
      }

      // 提醒时间
      Column({ space: 4 }) {
        Text('提醒时间 ⏰')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        Row() {
          Text(this.formReminderTime || '点击选择提醒日期和时间')
            .fontSize(FontSizes.NORMAL)
            .fontColor(this.formReminderTime ? Colors.TEXT_PRIMARY : Colors.TEXT_DISABLED)
            .layoutWeight(1)
          
          Text('⏰')
            .fontSize(FontSizes.LARGE)
        }
        .width('100%')
        .height(48)
        .padding({ left: 12, right: 12 })
        .backgroundColor(Colors.BACKGROUND)
        .borderRadius(8)
        .onClick(() => {
          this.showTimePickerDialog();
        })
        
        Text('设置后将在指定日期时间播放提醒铃声')
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_DISABLED)
          .margin({ top: 4 })
      }

      // 活动地点
      Column({ space: 4 }) {
        Text('活动地点')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextInput({ placeholder: '请输入活动地点（可选）', text: this.formLocation })
          .onChange((value: string) => {
            this.formLocation = value;
          })
          .backgroundColor(Colors.BACKGROUND)
      }

      // 成本费用
      Column({ space: 4 }) {
        Text('成本费用（元）')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextInput({ placeholder: '请输入成本费用（可选）', text: this.formCost })
          .onChange((value: string) => {
            this.formCost = value;
          })
          .type(InputType.Number)
          .backgroundColor(Colors.BACKGROUND)
      }

      // 备注
      Column({ space: 4 }) {
        Text('备注')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextArea({ placeholder: '请输入备注信息（可选）', text: this.formNotes })
          .onChange((value: string) => {
            this.formNotes = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .height(60)
      }
    }
    .width('100%')
  }

  // 获取选中索引
  private getSelectedIndex(type: string): number {
    const types = ['seeding', 'fertilizing', 'watering', 'spraying', 'harvesting', 'weeding', 'other'];
    return types.indexOf(type);
  }

  // 获取类型显示名称
  private getTypeDisplayName(type: string): string {
    const names: Record<string, string> = {
      'seeding': '🌱 播种',
      'fertilizing': '🌿 施肥', 
      'watering': '💧 浇水',
      'spraying': '🧴 喷药',
      'harvesting': '🌾 收获',
      'weeding': '🚫 除草',
      'other': '📋 其他'
    };
    return names[type] || '📋 其他';
  }

  @Builder
  ReminderFormDialog() {
    Column({ space: 16 }) {
      Text('添加农事提醒')
        .fontSize(FontSizes.LARGE)
        .fontWeight(FontWeight.Bold)
        .fontColor(Colors.TEXT_PRIMARY)

      this.ReminderFormContent()

      Row({ space: 12 }) {
        Button('取消')
          .backgroundColor(Colors.SURFACE)
          .fontColor(Colors.TEXT_SECONDARY)
          .onClick(() => {
            console.info('[FarmManagement] 🔘 点击提醒取消按钮');
            this.addReminderDialogController?.close();
            this.clearReminderForm();
          })
          .layoutWeight(1)

        Button('创建')
          .backgroundColor(Colors.PRIMARY)
          .fontColor(Colors.SURFACE)
          .onClick(() => {
            console.info('[FarmManagement] 🔘 点击提醒创建按钮');
            this.submitCreateReminder();
          })
          .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(20)
    .backgroundColor(Colors.SURFACE)
    .width('100%')
  }

  @Builder
  ReminderEditDialog() {
    Column({ space: 16 }) {
      Text('编辑农事提醒')
        .fontSize(FontSizes.LARGE)
        .fontWeight(FontWeight.Bold)
        .fontColor(Colors.TEXT_PRIMARY)

      this.ReminderFormContent()

      Row({ space: 12 }) {
        CustomButton({
          text: '取消',
          type: ButtonType.OUTLINE,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            this.editReminderDialogController?.close();
            this.clearReminderForm();
          }
        })
        .layoutWeight(1)

        CustomButton({
          text: '保存',
          type: ButtonType.PRIMARY,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            this.submitEditReminder();
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(20)
    .backgroundColor(Colors.SURFACE)
  }

  @Builder
  ReminderFormContent() {
    Column({ space: 12 }) {
      // 提醒类型选择
      Column({ space: 4 }) {
        Text('活动类型 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        Select([
          { value: '🌱 播种' },
          { value: '🌿 施肥' },
          { value: '💧 浇水' },
          { value: '🧴 喷药' },
          { value: '🌾 收获' },
          { value: '🚫 除草' },
          { value: '📋 其他' }
        ])
          .selected(this.getSelectedIndex(this.reminderActivityType))
          .value(this.getTypeDisplayName(this.reminderActivityType))
          .font({ size: FontSizes.NORMAL })
          .selectedOptionFont({ size: FontSizes.NORMAL })
          .optionFont({ size: FontSizes.NORMAL })
          .onSelect((index: number, value: string) => {
            const types = ['seeding', 'fertilizing', 'watering', 'spraying', 'harvesting', 'weeding', 'other'];
            this.reminderActivityType = types[index];
          })
      }

      // 提醒标题
      Column({ space: 4 }) {
        Text('提醒标题 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextInput({ placeholder: '请输入提醒标题', text: this.reminderTitle })
          .onChange((value: string) => {
            this.reminderTitle = value;
          })
          .backgroundColor(Colors.BACKGROUND)
      }

      // 提醒描述
      Column({ space: 4 }) {
        Text('提醒描述 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextArea({ placeholder: '请描述提醒的具体内容', text: this.reminderDescription })
          .onChange((value: string) => {
            this.reminderDescription = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .height(80)
      }

      // 提醒日期
      Column({ space: 4 }) {
        Text('提醒日期 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        TextInput({ placeholder: 'YYYY-MM-DD', text: this.reminderDate })
          .onChange((value: string) => {
            this.reminderDate = value;
          })
          .type(InputType.Normal)
          .backgroundColor(Colors.BACKGROUND)
      }

      // 是否重复
      Row({ space: 12 }) {
        Text('是否重复')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)

        Toggle({ type: ToggleType.Switch, isOn: this.reminderIsRepeating })
          .selectedColor(Colors.PRIMARY)
          .onChange((isOn: boolean) => {
            console.info('[FarmManagement] 🔄 重复开关切换:', isOn);
            this.reminderIsRepeating = isOn;
            if (!isOn) {
              this.reminderRepeatInterval = '';
              console.info('[FarmManagement] 清空重复间隔');
            } else {
              // 开启重复时，设置默认间隔为"每日"
              this.reminderRepeatInterval = 'daily';
              console.info('[FarmManagement] 设置默认重复间隔为daily');
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      // 重复间隔（仅在重复时显示）
      if (this.reminderIsRepeating) {
        Column({ space: 4 }) {
          Text('重复间隔 *')
            .fontSize(FontSizes.NORMAL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Select([
            { value: '每日' },
            { value: '每周' },
            { value: '每月' }
          ])
            .selected(this.getRepeatIntervalIndex(this.reminderRepeatInterval))
            .value(this.getRepeatIntervalDisplayName(this.reminderRepeatInterval))
            .font({ size: FontSizes.NORMAL })
            .selectedOptionFont({ size: FontSizes.NORMAL })
            .optionFont({ size: FontSizes.NORMAL })
            .onSelect((index: number, value: string) => {
              const intervals = ['daily', 'weekly', 'monthly'];
              this.reminderRepeatInterval = intervals[index];
            })
        }
      }
    }
    .width('100%')
  }

  // 获取重复间隔索引
  private getRepeatIntervalIndex(interval: string): number {
    const intervals = ['daily', 'weekly', 'monthly'];
    return Math.max(0, intervals.indexOf(interval));
  }

  // 获取重复间隔显示名称
  private getRepeatIntervalDisplayName(interval: string): string {
    const names: Record<string, string> = {
      'daily': '每日',
      'weekly': '每周',
      'monthly': '每月'
    };
    return names[interval] || '每日';
  }
  
  // ==================== 日历相关方法 ====================
  
  // 初始化日历
  private initializeCalendar() {
    this.generateCalendarDates();
    this.loadMonthActivities();
  }
  
  // 生成日历日期
  private generateCalendarDates() {
    const year = this.currentYear;
    const month = this.currentMonth;
    const firstDay = new Date(year, month - 1, 1);
    const lastDay = new Date(year, month, 0);
    const daysInMonth = lastDay.getDate();
    const startWeekday = firstDay.getDay(); // 0 = Sunday, 1 = Monday, ...
    
    this.calendarDates = [];
    
    // 添加上月的空白日期
    for (let i = 0; i < startWeekday; i++) {
      this.calendarDates.push(0);
    }
    
    // 添加当月的日期
    for (let day = 1; day <= daysInMonth; day++) {
      this.calendarDates.push(day);
    }
    
    console.info(`[Calendar] 生成日历: ${year}年${month}月, 共${daysInMonth}天`);
  }
  
  // 加载月份农事活动
  private async loadMonthActivities() {
    try {
      const year = this.currentYear;
      const month = this.currentMonth;
      const startDate = `${year}-${String(month).padStart(2, '0')}-01`;
      const lastDay = new Date(year, month, 0).getDate();
      const endDate = `${year}-${String(month).padStart(2, '0')}-${String(lastDay).padStart(2, '0')}`;
      
      console.info(`[Calendar] 加载月份活动: ${startDate} 到 ${endDate}`);
      
      this.isLoading = true;
      const response = await this.apiService.getFarmActivitiesByDateRange(startDate, endDate);
      
      if (response.success && response.data) {
        this.monthActivities = response.data;
        console.info(`[Calendar] 加载到 ${this.monthActivities.length} 个本月活动`);
        
        // 批量设置所有未完成活动的提醒
        this.reminderService.scheduleMultipleReminders(this.monthActivities);
      } else {
        this.monthActivities = [];
      }
    } catch (error) {
      console.error('[Calendar] 加载月份活动失败:', error);
      this.monthActivities = [];
    } finally {
      this.isLoading = false;
    }
  }
  
  // 切换到上个月
  private previousMonth() {
    if (this.currentMonth === 1) {
      this.currentYear--;
      this.currentMonth = 12;
    } else {
      this.currentMonth--;
    }
    this.generateCalendarDates();
    this.loadMonthActivities();
  }
  
  // 切换到下个月
  private nextMonth() {
    if (this.currentMonth === 12) {
      this.currentYear++;
      this.currentMonth = 1;
    } else {
      this.currentMonth++;
    }
    this.generateCalendarDates();
    this.loadMonthActivities();
  }
  
  // 获取指定日期的活动
  private getDateActivities(day: number): FarmActivityInfo[] {
    if (day === 0) return [];
    
    const dateStr = `${this.currentYear}-${String(this.currentMonth).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
    return this.monthActivities.filter((activity: FarmActivityInfo) => activity.activityDate === dateStr);
  }
  
  // 选择日期
  private selectDate(day: number) {
    if (day === 0) return;
    
    this.selectedDate = `${this.currentYear}-${String(this.currentMonth).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
    console.info('[Calendar] 选择日期:', this.selectedDate);
  }
  
  // 判断是否为今天
  private isToday(day: number): boolean {
    if (day === 0) return false;
    
    const today = new Date();
    return this.currentYear === today.getFullYear() && 
           this.currentMonth === today.getMonth() + 1 && 
           day === today.getDate();
  }
  
  // 判断是否为选中日期
  private isSelectedDate(day: number): boolean {
    if (day === 0) return false;
    
    const dateStr = `${this.currentYear}-${String(this.currentMonth).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
    return this.selectedDate === dateStr;
  }

  // =================== 治疗措施收藏相关方法 ===================

  /**
   * 保存治疗措施收藏
   */
  private async saveTreatmentFavorite() {
    if (this.isSavingFavorite) {
      return;
    }

    // 验证必要数据
    if (!this.diseaseInput.trim()) {
      this.showToastMessage('请输入病虫害名称', ToastType.WARNING);
      return;
    }

    if (!this.fieldAreaInput.trim()) {
      this.showToastMessage('请输入农田面积', ToastType.WARNING);
      return;
    }

    if (this.recommendedPesticides.length === 0) {
      this.showToastMessage('没有AI推荐数据可收藏', ToastType.WARNING);
      return;
    }

    this.isSavingFavorite = true;

    try {
      console.info('🔖 开始保存治疗措施收藏');
      
      // 计算总成本
      const totalCost = this.recommendedPesticides.reduce((sum, pesticide) => sum + pesticide.totalCost, 0);

      // 构造收藏请求数据
      const favoriteRequest: TreatmentFavoriteRequest = {
        diseaseName: this.diseaseInput.trim(),
        fieldArea: parseFloat(this.fieldAreaInput),
        budget: this.budgetInput.trim() ? parseFloat(this.budgetInput) : undefined,
        pesticides: this.recommendedPesticides.map((pesticide): RecommendedPesticideRequest => ({
          name: pesticide.name,
          type: pesticide.type || '',
          dosage: pesticide.dosage || '',
          price: pesticide.costPerMu || 0,
          totalPrice: pesticide.totalCost || 0,
          usage: pesticide.usage || '',
          precautions: pesticide.safetyNote || '',
          effectiveness: pesticide.reason || ''
        })),
        combinationAdvice: this.combinationAdvice,
        recommendSummary: this.recommendSummary,
        totalCost: totalCost
      };

      // 调用API保存收藏
      const response = await this.apiService.addTreatmentFavorite(favoriteRequest);
      
      if (response.success) {
        console.info('✅ 治疗措施收藏保存成功');
        this.showToastMessage('收藏成功！', ToastType.SUCCESS);
        
        // 更新收藏状态，使用后端返回的真实收藏ID
        this.isFavorited = true;
        this.currentFavoriteId = response.data !== undefined && response.data !== null ? Number(response.data) : null; // 安全转换为number类型
      } else {
        console.error('❌ 治疗措施收藏保存失败:', response.message);
        this.showToastMessage(response.message || '收藏失败', ToastType.ERROR);
      }
    } catch (error) {
      console.error('❌ 治疗措施收藏异常:', JSON.stringify(error));
      const errorMsg = error instanceof Error ? error.message : '未知错误';
      this.showToastMessage(`收藏失败: ${errorMsg}`, ToastType.ERROR);
    } finally {
      this.isSavingFavorite = false;
    }
  }

  // =================== 农药推荐相关方法 ===================

  /**
   * 取消AI推荐
   */
  private cancelAIRecommend() {
    console.info('🛑 用户请求中断AI推荐');
    
    // 🔥 立即更新UI状态
    this.isRecommending = false;
    
    // 调用ApiService取消请求
    this.apiService.cancelAIRecommend();
    
    // 🔥 清空推荐结果，显示"已打断"提示
    this.recommendedPesticides = [];
    this.combinationAdvice = '';
    this.recommendSummary = '⏹️ 已打断';
    
    this.showToastMessage('已打断', ToastType.INFO);
    console.info('✅ AI推荐已打断，后续响应将被忽略');
  }

  /**
   * AI智能推荐农药
   */
  private async requestAIRecommend() {
    if (!this.diseaseInput || !this.fieldAreaInput) {
      this.showToastMessage('请输入病虫害名称和农田面积', ToastType.WARNING);
      return;
    }

    // 重置收藏状态
    this.resetFavoriteState();

    const fieldArea = parseFloat(this.fieldAreaInput);
    if (isNaN(fieldArea) || fieldArea <= 0) {
      this.showToastMessage('农田面积必须是大于0的数字', ToastType.WARNING);
      return;
    }

    let budget: number | undefined = undefined;
    if (this.budgetInput) {
      budget = parseFloat(this.budgetInput);
      if (isNaN(budget) || budget <= 0) {
        this.showToastMessage('预算必须是大于0的数字', ToastType.WARNING);
        return;
      }
    }

    this.isRecommending = true;
    this.recommendedPesticides = [];
    this.combinationAdvice = '';
    this.recommendSummary = '';

    try {
      console.info('🤖 开始AI推荐农药');
      this.showToastMessage('AI正在分析中，请稍候...', ToastType.INFO);
      
      const result = await this.apiService.aiRecommendPesticides(
        this.diseaseInput,
        fieldArea,
        budget
      );

      // 🔥 检查是否已被用户中断，如果已中断则不再处理响应
      if (!this.isRecommending) {
        console.info('⏹️ AI推荐已被用户中断，忽略响应结果');
        return;
      }

      if (result.success && result.pesticides && result.pesticides.length > 0) {
        this.recommendedPesticides = result.pesticides;
        this.combinationAdvice = result.combination || '';
        this.recommendSummary = result.summary || '';
        this.showToastMessage(`✅ AI推荐完成，找到${result.pesticides.length}种合适的农药`, ToastType.SUCCESS);
        console.info('✅ AI推荐成功，农药数量:', result.pesticides.length);
      } else {
        this.showToastMessage(result.message || 'AI推荐失败，请重试', ToastType.ERROR);
        console.error('❌ AI推荐失败:', result.message);
      }
    } catch (error) {
      // 🔥 检查是否已被用户中断
      if (!this.isRecommending) {
        console.info('⏹️ AI推荐已被用户中断，忽略错误处理');
        return;
      }
      
      console.error('❌ AI推荐异常:', JSON.stringify(error));
      const errorMsg = error instanceof Error ? error.message : '未知错误';
      this.showToastMessage(`请求失败: ${errorMsg}`, ToastType.ERROR);
    } finally {
      // 只有在没有被中断的情况下才重置状态
      if (this.isRecommending) {
        this.isRecommending = false;
      }
    }
  }

  /**
   * 查询农药列表（支持分页、搜索、分类筛选）
   */
  private async loadPesticideList() {
    try {
      console.info(`📋 加载农药列表 - 第${this.currentPage}页, 分类: ${this.pesticideCategory}, 关键词: ${this.pesticideSearchKeyword}`);
      
      const pageSize = 6; // 每页显示6个（Grid 3行x2列）
      const response = await this.apiService.getPesticideList(
        this.currentPage, 
        pageSize,
        this.pesticideSearchKeyword || undefined,
        this.pesticideCategory || undefined
      );
      
      if (response.success && response.data) {
        this.pesticideList = response.data.records.map((item): Pesticide => {
          return {
            id: item.id.toString(),
            name: item.name,
            type: item.type,
            ingredient: item.ingredient,
            targetPests: item.targetPests,
            unitPrice: item.unitPrice,
            specification: item.specification,
            dosage: item.dosage,
            usageMethod: item.usageMethod,
            safetyInterval: item.safetyInterval,
            manufacturer: item.manufacturer,
            description: item.description,
            precautions: item.precautions,
            recommended: item.recommended === 1,
            inStock: item.inStock === 1,
            createTime: new Date().toISOString()
          };
        });
        
        // 计算总页数
        if (response.data.total && response.data.size) {
          this.totalPages = Math.ceil(response.data.total / response.data.size);
        } else {
          this.totalPages = 1;
        }
        
        console.info(`✅ 加载到${this.pesticideList.length}条农药记录，共${response.data.total}条，${this.totalPages}页`);
      }
    } catch (error) {
      console.error('❌ 加载农药列表失败:', JSON.stringify(error));
    }
  }

  /**
   * 清空推荐表单
   */
  private clearRecommendForm() {
    this.diseaseInput = '';
    this.fieldAreaInput = '';
    this.budgetInput = '';
    this.recommendedPesticides = [];
    this.combinationAdvice = '';
    this.recommendSummary = '';
  }

  /**
   * 显示农药详情对话框
   */
  private showPesticideDetailDialog(pesticide: Pesticide) {
    AlertDialog.show({
      title: pesticide.name,
      message: this.buildPesticideDetailMessage(pesticide),
      autoCancel: true,
      alignment: DialogAlignment.Center,
      gridCount: 4,
      primaryButton: {
        value: '关闭',
        action: () => {
          console.info('关闭农药详情对话框');
        }
      }
    });
  }

  /**
   * 构建农药详情信息
   */
  private buildPesticideDetailMessage(pesticide: Pesticide): string {
    let message = '';
    
    if (pesticide.type) {
      message += `类型：${pesticide.type}\n`;
    }
    if (pesticide.ingredient) {
      message += `成分：${pesticide.ingredient}\n`;
    }
    if (pesticide.targetPests) {
      message += `适用：${pesticide.targetPests}\n`;
    }
    if (pesticide.unitPrice) {
      message += `价格：¥${pesticide.unitPrice}/${pesticide.specification || '单位'}\n`;
    }
    if (pesticide.dosage) {
      message += `用量：${pesticide.dosage}\n`;
    }
    if (pesticide.usageMethod) {
      message += `用法：${pesticide.usageMethod}\n`;
    }
    if (pesticide.safetyInterval) {
      message += `安全间隔期：${pesticide.safetyInterval}天\n`;
    }
    if (pesticide.manufacturer) {
      message += `生产商：${pesticide.manufacturer}\n`;
    }
    if (pesticide.description) {
      message += `\n描述：${pesticide.description}\n`;
    }
    if (pesticide.precautions) {
      message += `\n注意事项：${pesticide.precautions}`;
    }
    
    return message || '暂无详细信息';
  }

  // =================== UI Builder ===================

  /**
   * 成本管理视图（农药推荐）
   */
  @Builder
  CostManagementView() {
    Column({ space: 16 }) {
      // ========== 1. 农药库（顶部，左右分栏布局）==========
      Column({ space: 12 }) {
        // 标题行
        Row({ space: 8 }) {
          Text('🏪')
            .fontSize(24)
          Text('农药库')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .layoutWeight(1)
          
          Text(`共${this.pesticideList.length}种`)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
        }
        .width('100%')

        // 搜索框和搜索按钮
        Row({ space: 8 }) {
          TextInput({ placeholder: '🔍 搜索农药名称、病虫害...', text: this.pesticideSearchKeyword })
            .onChange((value: string) => {
              this.pesticideSearchKeyword = value;
            })
            .backgroundColor(Colors.BACKGROUND)
            .borderRadius(8)
            .layoutWeight(1)
          
          CustomButton({
            text: '搜索',
            type: ButtonType.PRIMARY,
            buttonSize: ButtonSize.SMALL,
            onButtonClick: () => {
              this.currentPage = 1;
              this.loadPesticideList();
            }
          })
            .width(60)
        }
        .width('100%')

        // 左右分栏：左边紧凑分类，右边农药卡片
        Row({ space: 8 }) {
          // 左侧分类栏（更紧凑）
          Column({ space: 6 }) {
            ForEach(['all', '杀虫剂', '杀菌剂', '除草剂'], (category: string) => {
              Text(category === 'all' ? '全部' : category)
                .fontSize(FontSizes.SMALL)
                .fontColor(this.pesticideCategory === category ? Colors.SURFACE : Colors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Medium)
                .padding({ left: 8, right: 8, top: 8, bottom: 8 })
                .backgroundColor(this.pesticideCategory === category ? Colors.PRIMARY : Colors.BACKGROUND)
                .borderRadius(6)
                .width(60)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  this.pesticideCategory = category;
                  this.currentPage = 1;
                  this.loadPesticideList();
                })
            })
          }
          .alignItems(HorizontalAlign.Start)

          // 右侧农药卡片区域
          Column({ space: 10 }) {
            if (this.pesticideList.length === 0) {
              Column() {
                Text('🔍')
                  .fontSize(40)
                  .margin({ bottom: 8 })
                Text('暂无农药数据')
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
              .width('100%')
              .height(200)
              .justifyContent(FlexAlign.Center)
            } else {
              // 农药小卡片网格（2列，更美观）
              Grid() {
                ForEach(this.pesticideList, (pesticide: Pesticide) => {
                  GridItem() {
                    Column({ space: 6 }) {
                      // 顶部：名称
                      Text(pesticide.name)
                        .fontSize(FontSizes.NORMAL)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Colors.TEXT_PRIMARY)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .width('100%')

                      // 类型徽章
                      Row({ space: 4 }) {
                        if (pesticide.type) {
                          Text(pesticide.type)
                            .fontSize(FontSizes.TINY)
                            .fontColor(Colors.PRIMARY)
                            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                            .backgroundColor(Colors.PRIMARY + '15')
                            .borderRadius(3)
                        }
                      }

                      // 适用病虫害
                      Text(pesticide.targetPests)
                        .fontSize(FontSizes.SMALL)
                        .fontColor(Colors.TEXT_SECONDARY)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .width('100%')

                      // 底部：价格和标签
                      Row() {
                        Text(`¥${pesticide.unitPrice}`)
                          .fontSize(FontSizes.NORMAL)
                          .fontColor(Colors.PRIMARY)
                          .fontWeight(FontWeight.Bold)
                          .layoutWeight(1)
                        
                        Row({ space: 4 }) {
                          if (pesticide.recommended) {
                            Text('荐')
                              .fontSize(FontSizes.TINY)
                              .fontColor(Colors.SUCCESS)
                              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                              .backgroundColor(Colors.SUCCESS + '20')
                              .borderRadius(3)
                          }
                          if (pesticide.inStock) {
                            Text('货')
                              .fontSize(FontSizes.TINY)
                              .fontColor(Colors.INFO)
                              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                              .backgroundColor(Colors.INFO + '20')
                              .borderRadius(3)
                          }
                        }
                      }
                      .width('100%')
                      .alignItems(VerticalAlign.Center)
                    }
                    .width('100%')
                    .padding(10)
                    .backgroundColor(Colors.SURFACE)
                    .borderRadius(8)
                    .shadow({ radius: 2, color: '#10000000', offsetY: 1 })
                    .onClick(() => {
                      this.showPesticideDetailDialog(pesticide);
                    })
                  }
                })
              }
              .columnsTemplate('1fr 1fr')
              .rowsGap(8)
              .columnsGap(8)
              .width('100%')
              .height(240)

              // 分页条
              Row({ space: 8 }) {
                Text(`第 ${this.currentPage}/${this.totalPages} 页`)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .layoutWeight(1)

                Row({ space: 8 }) {
                  // 上一页
                  Text('◀')
                    .fontSize(FontSizes.SMALL)
                    .fontColor(this.currentPage > 1 ? Colors.PRIMARY : Colors.TEXT_DISABLED)
                    .padding(6)
                    .backgroundColor(Colors.BACKGROUND)
                    .borderRadius(4)
                    .onClick(() => {
                      if (this.currentPage > 1) {
                        this.currentPage--;
                        this.loadPesticideList();
                      }
                    })
                  
                  // 下一页
                  Text('▶')
                    .fontSize(FontSizes.SMALL)
                    .fontColor(this.currentPage < this.totalPages ? Colors.PRIMARY : Colors.TEXT_DISABLED)
                    .padding(6)
                    .backgroundColor(Colors.BACKGROUND)
                    .borderRadius(4)
                    .onClick(() => {
                      if (this.currentPage < this.totalPages) {
                        this.currentPage++;
                        this.loadPesticideList();
                      }
                    })
                }
              }
              .width('100%')
              .padding({ top: 8 })
            }
          }
          .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(12)

      // ========== 2. 智能农药推荐区域 ==========
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Text('🌾')
            .fontSize(24)
          Text('智能农药推荐')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
        }

        Text('输入病虫害和农田信息，AI为您推荐最合适的农药方案')
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_SECONDARY)
          .margin({ top: 4 })
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(12)

      // 推荐表单 - 水平布局
      Column({ space: 12 }) {
        // 输入行 - 水平排列
        Row({ space: 12 }) {
          // 病虫害输入
          Column({ space: 4 }) {
            Text('病虫害 *')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            TextInput({ placeholder: '稻瘟病', text: this.diseaseInput })
              .onChange((value: string) => {
                this.diseaseInput = value;
              })
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
          }
          .layoutWeight(2)

          // 农田面积输入
          Column({ space: 4 }) {
            Text('面积(亩) *')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            TextInput({ placeholder: '10', text: this.fieldAreaInput })
              .type(InputType.Number)
              .onChange((value: string) => {
                this.fieldAreaInput = value;
              })
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
          }
          .layoutWeight(1)

          // 预算输入（可选）
          Column({ space: 4 }) {
            Text('预算(元)')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            TextInput({ placeholder: '500', text: this.budgetInput })
              .type(InputType.Number)
              .onChange((value: string) => {
                this.budgetInput = value;
              })
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
          }
          .layoutWeight(1)
        }
        .width('100%')

        // 操作按钮行 - 重新设计，简洁美观
        if (this.isRecommending) {
          // AI分析中：只显示中断按钮
          Row({ space: 12 }) {
            Row({ space: 8 }) {
              Image($r('app.media.Stop'))
                .width(24)
                .height(24)
                .fillColor(Colors.ERROR)
              Text('中断')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.ERROR)
            }
            .width('100%')
            .height(44)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(Colors.SURFACE)
            .borderRadius(8)
            .border({ width: 1, color: Colors.ERROR })
            .onClick(() => {
              this.cancelAIRecommend();
            })
          }
          .width('100%')
        } else {
          // 非AI分析时：显示清空和获取AI推荐按钮
          Row({ space: 12 }) {
            Row({ space: 8 }) {
              Image($r('app.media.Clear'))
                .width(24)
                .height(24)
                .fillColor(Colors.TEXT_SECONDARY)
              Text('清空')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)
            }
            .layoutWeight(1)
            .height(44)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(Colors.SURFACE)
            .borderRadius(8)
            .border({ width: 1, color: Colors.DIVIDER })
            .onClick(() => {
              this.clearRecommendForm();
            })

            CustomButton({
              text: '获取AI推荐',
              type: ButtonType.PRIMARY,
              buttonSize: ButtonSize.MEDIUM,
              onButtonClick: () => {
                this.requestAIRecommend();
              }
            })
              .layoutWeight(2)
          }
          .width('100%')

          // 收藏按钮（只在有AI推荐结果时显示）
          if (this.recommendedPesticides.length > 0) {
            Row() {
              CustomButton({
                text: this.isSavingFavorite ? 
                  (this.isFavorited ? '取消中...' : '收藏中...') : 
                  (this.isFavorited ? '取消收藏' : '收藏'),
                type: this.isFavorited ? ButtonType.OUTLINE : ButtonType.SECONDARY,
                buttonSize: ButtonSize.MEDIUM,
                loading: this.isSavingFavorite,
                onButtonClick: () => {
                  if (this.isFavorited) {
                    this.removeTreatmentFavorite();
                  } else {
                    this.saveTreatmentFavorite();
                  }
                }
              })
                .width('100%')
            }
            .width('100%')
            .margin({ top: 12 })
          }
        }
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(12)

      // AI分析中提示
      if (this.isRecommending) {
        Column({ space: 12 }) {
          Row({ space: 12 }) {
            LoadingProgress()
              .width(24)
              .height(24)
              .color(Colors.PRIMARY)
            
            Text('AI正在分析中...')
              .fontSize(FontSizes.NORMAL)
              .fontColor(Colors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Medium)
          }
          
          Text('AI正在查询农药数据库、计算成本并生成推荐方案，大约需要30秒，请耐心等待')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
            .lineHeight(20)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Colors.PRIMARY + '10')
        .borderRadius(12)
        .border({ width: 1, color: Colors.PRIMARY + '30' })
      }

      // AI推荐结果 - 农药卡片列表
      if (this.recommendedPesticides.length > 0) {
        Column({ space: 12 }) {
          // 标题和总结
          Row({ space: 8 }) {
            Text('🤖')
              .fontSize(20)
            Text(`AI推荐方案 (${this.recommendedPesticides.length}种农药)`)
              .fontSize(FontSizes.LARGE)
              .fontWeight(FontWeight.Bold)
              .fontColor(Colors.TEXT_PRIMARY)
          }

          // 推荐总结
          if (this.recommendSummary) {
            Text(this.recommendSummary)
              .fontSize(FontSizes.NORMAL)
              .fontColor(Colors.TEXT_PRIMARY)
              .lineHeight(22)
              .padding(12)
              .width('100%')
              .backgroundColor(Colors.PRIMARY + '08')
              .borderRadius(8)
          }

          // 配合使用建议
          if (this.combinationAdvice) {
            Row({ space: 8 }) {
              Text('💡')
                .fontSize(18)
              Text(this.combinationAdvice)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
                .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#FFF4E6')
            .borderRadius(8)
          }

          // 农药卡片列表
          ForEach(this.recommendedPesticides, (pesticide: AIRecommendedPesticide, index: number) => {
            Column({ space: 8 }) {
              // 卡片头部 - 农药名称和价格
              Row({ space: 12 }) {
                Column({ space: 4 }) {
                  Text(`${index + 1}. ${pesticide.name}`)
                    .fontSize(FontSizes.NORMAL)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Colors.TEXT_PRIMARY)
                  
                  if (pesticide.type) {
                    Text(pesticide.type)
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)
                      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                      .backgroundColor(Colors.BACKGROUND)
                      .borderRadius(4)
                  }
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Column({ space: 2 }) {
                  Text(`${pesticide.costPerMu.toFixed(2)}元/亩`)
                    .fontSize(FontSizes.NORMAL)
                    .fontColor(Colors.PRIMARY)
                    .fontWeight(FontWeight.Medium)
                  Text(`总计: ${pesticide.totalCost.toFixed(2)}元`)
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .alignItems(HorizontalAlign.End)
              }
              .width('100%')

              // 推荐理由
              Row({ space: 6 }) {
                Text('✓')
                  .fontSize(16)
                  .fontColor(Colors.SUCCESS)
                Text(pesticide.reason)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_PRIMARY)
                  .layoutWeight(1)
                  .lineHeight(20)
              }
              .width('100%')

              // 使用方法
              Row({ space: 6 }) {
                Text('📝')
                  .fontSize(14)
                Text(pesticide.usage)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .layoutWeight(1)
                  .lineHeight(20)
              }
              .width('100%')

              // 安全提示
              if (pesticide.safetyNote) {
                Row({ space: 6 }) {
                  Text('⚠️')
                    .fontSize(14)
                  Text(pesticide.safetyNote)
                    .fontSize(FontSizes.SMALL)
                    .fontColor('#FF6B00')
                    .layoutWeight(1)
                    .lineHeight(20)
                }
                .width('100%')
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Colors.SURFACE)
            .borderRadius(12)
            .border({ width: 1, color: Colors.DIVIDER })
            .onClick(() => {
              this.selectedPesticide = pesticide;
              this.showPesticideDetail = true;
            })
          })
        }
        .width('100%')
      }

    }
    .width('100%')
  }
}


